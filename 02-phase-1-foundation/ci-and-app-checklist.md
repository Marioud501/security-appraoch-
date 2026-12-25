# Branch Protection, Logging & App Security Checklist (Steps 4.1, 4.5, 4.6)

Use this checklist for every application repository.

## 4.1 Branch protection (`main`)
- [ ] Require pull request before merging (at least 1 approving review).
- [ ] Require status checks from [secure-ci.yml](../.github/workflows/secure-ci.yml) to pass (`checks`, `build-and-scan`).
- [ ] Dismiss stale approvals on new commits; block force pushes and branch deletion.
- [ ] Enable GitHub secret scanning / push protection if available.

## 4.5 Config, `.env`, and safe logging
- [ ] Keep **non-secret URLs/flags** in ConfigMap or `.env` variables.
- [ ] Store **API keys, tokens, DB passwords, signing keys** in a secret manager (ESO / mounted files), never in Git or image layers.
- [ ] Redact `Authorization`, `Cookie`, API keys, passwords, and personal data from logs, traces, and error messages.

## 4.6 App security checks (OWASP API Security Top 10)
- [ ] Object-level & function-level authorization checked on **every** endpoint (prevent BOLA/BFLA).
- [ ] Input validation & strict schemas on all incoming requests.
- [ ] Rate limiting and timeouts on public and sensitive endpoints.
- [ ] Idempotency keys and replay protection on financial / state-changing requests.
- [ ] Audit trail recorded for sensitive actions (who, what, when, result — no secret values).
