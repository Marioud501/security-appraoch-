# Branch Protection, Logging & App Security — Execution Runbook (Steps 4.1, 4.5, 4.6)

Copy-ready **Do → Verify → Rollback** steps so any engineer can apply these without searching.
Replace `<org>`, `<repo>`, and `<namespace>` before running.

---

## 4.1 Branch protection (`main`)

**Goal:** no one can push unreviewed code, force-push, or merge with failing CI checks.

### Do
**Option A — GitHub CLI (recommended):**
```bash
gh api --method PUT repos/<org>/<repo>/branches/main/protection \
  -H "Accept: application/vnd.github+json" \
  --input - <<'EOF'
{
  "required_status_checks": {
    "strict": true,
    "contexts": ["checks", "build-and-scan"]
  },
  "enforce_admins": true,
  "required_pull_request_reviews": {
    "dismiss_stale_reviews": true,
    "required_approving_review_count": 1
  },
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
EOF
```
**Option B — GitHub UI:** *Settings → Branches → Add branch protection rule* (`main`):
1. Check **Require a pull request before merging** (1 approval, **Dismiss stale pull request approvals**).
2. Check **Require status checks to pass before merging** → select `checks` and `build-and-scan`.
3. Keep **Allow force pushes** and **Allow deletions** unchecked.
4. Under *Settings → Code security and analysis*, enable **Secret scanning** and **Push protection**.

### Verify
```bash
gh api repos/<org>/<repo>/branches/main/protection \
  --jq '{checks:.required_status_checks.contexts,approvals:.required_pull_request_reviews.required_approving_review_count,forcePush:.allow_force_pushes.enabled}'
```
Expected: `checks: ["checks","build-and-scan"]`, `approvals: 1`, `forcePush: false`.

### Rollback
```bash
gh api --method DELETE repos/<org>/<repo>/branches/main/protection
```

**Official docs:**
[GitHub — About protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches) ·
[GitHub — Secret scanning push protection](https://docs.github.com/en/code-security/secret-scanning/push-protection-for-repositories-and-organizations)

---

## 4.5 Config, `.env`, and safe logging

**Goal:** non-secret URLs/flags stay in a ConfigMap (or `.env`); real secrets live in your secret
manager and never appear in Git, images, or logs.

### Do
1. **Put non-secret config (like a remote endpoint URL) in a ConfigMap:**
   ```yaml
   apiVersion: v1
   kind: ConfigMap
   metadata:
     name: backend-config
     namespace: <namespace>
   data:
     INTEGRATION_API_URL: "https://integration.example.com"
   ```
   Reference it in the Deployment with `envFrom: [{ configMapRef: { name: backend-config } }]`.
2. **Move secrets (API keys, DB passwords, signing keys) out of `.env` into Secret Manager / ESO:**
   follow [03-secrets-management.md](../docs/03-secrets-management.md) and mount them read-only as files.
3. **Redact sensitive fields in application logs:** strip `Authorization`, `Cookie`, `X-Api-Key`,
   passwords, tokens, and personal data before writing any log line or error trace.

### Verify
```bash
# Confirm no .env files or real keys are tracked in Git
git ls-files '*.env*' '.env'
# Confirm gitleaks finds 0 secrets
gitleaks detect --source . --no-git --redact
```
Expected: no `.env` files committed, and `gitleaks` reports `no leaks found`.

### Rollback
Revert the ConfigMap/Deployment commit in Git. If a real secret was ever committed, **rotate it
immediately** (deleting the file does not erase Git history).

**Official docs:**
[Kubernetes ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/) ·
[OWASP Logging Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html)

---

## 4.6 App security checks (OWASP API Security Top 10)

**Goal:** catch business-logic and API bugs that Kubernetes and firewalls cannot stop.

### Do (check in every PR touching an API endpoint)
- [ ] **Authorization on every endpoint:** verify the logged-in user/tenant owns the requested object (prevents BOLA/BFLA).
- [ ] **Strict input validation:** validate request body, query params, and types against a schema; reject unknown fields.
- [ ] **Rate limiting & timeouts:** cap requests per user/IP and set outbound HTTP timeouts.
- [ ] **Idempotency & replay protection:** require an idempotency key on state-changing/financial requests.
- [ ] **Audit trail:** record who did what, when, and pass/fail — with zero secret values.

### Verify
- Add automated integration tests proving: user A **cannot** read/modify user B's resource (`403`/`404`),
  replaying the same state-changing request does **not** double-execute, and missing/invalid auth returns `401`.
- Run OWASP ZAP baseline scan against **staging only** (never prod):
  ```bash
  docker run --rm -t ghcr.io/zaproxy/zaproxy:stable zap-baseline.py -t https://<staging-host>
  ```

### Rollback
Fix regressions via normal PR revert and re-run the test suite.

**Official docs:**
[OWASP API Security Top 10](https://owasp.org/API-Security/) ·
[OWASP ZAP Baseline Scan](https://www.zaproxy.org/docs/docker/baseline-scan/)
