# 4C Security Plan (Step-by-Step, Beginner-Friendly)

> **Goal:** secure **any Kubernetes project** across 4 layers — **Cloud → Cluster → Container → Code**
> — in small steps anyone can follow, even with **no security background**. Mapped to CKS domains.

[← Back to main README](../README.md) · Deeper theory: [4C model](01-4c-security-model.md)

## How to follow this plan (3 rules)
1. **Go in order:** Sprint 1 → Sprint 2 → Sprint 3 → Sprint 4 (don't skip straight to advanced tools).
2. **Staging first:** never turn on a blocking rule in production before testing it in staging.
3. **Save proof:** each step has a **Done when** check — save a screenshot or script output so you can prove it later.

```mermaid
flowchart LR
  S1["Sprint 1: Basics<br/>Logins · Scans · RBAC · CI"] --> S2["Sprint 2: Protect Pods<br/>Audit · PSS · Hardened pods · Secrets"]
  S2 --> S3["Sprint 3: Network & Cloud<br/>Firewall · TLS · Roles · SBOM"]
  S3 --> S4["Sprint 4: Enforce & Watch<br/>Kyverno · Signing · Falco · Recovery"]
```

---

## 1. Cloud — Protect your cloud account & servers

*CKS domains: Cluster Setup & Hardening · System Hardening*

| Step | What to do | Plain meaning | Open & apply | Done when |
|---|---|---|---|---|
| 1.1 | Enable SSO + MFA; delete shared/old keys | Everyone logs in with their own account + 2FA | [Run cloud-and-nodes.md#11](../02-phase-1-foundation/cloud-and-nodes.md#11-sso-mfa--remove-static-access-keys) | Old/shared keys deleted |
| 1.2 | Make Kubernetes API private (or IP-allowlisted) | Strangers on the internet can't hit the cluster API | [Run cloud-and-nodes.md#12](../02-phase-1-foundation/cloud-and-nodes.md#12-restrict-kubernetes-api-endpoint) | Public access is off |
| 1.3 | Turn on KMS encryption & cloud audit logs | Stored data is scrambled; cloud actions are recorded | [Run cloud-and-nodes.md#13](../02-phase-1-foundation/cloud-and-nodes.md#13-kms-encryption-at-rest--control-plane-audit-logs) · [encryption.md](../examples/kubernetes/encryption.md) | Settings saved as proof |
| 1.4 | Give each app its own cloud role (workload identity) | An app can only read *its own* cloud secrets/files | [Run cloud-and-nodes.md#14](../02-phase-1-foundation/cloud-and-nodes.md#14-workload-identity-give-each-pod-its-own-cloud-role) · [app-serviceaccount.yaml](../02-phase-1-foundation/manifests/app-serviceaccount.yaml) | Other secrets are denied |
| 1.5 | Lock down firewalls & outbound traffic | Only approved apps/external URLs can connect | [Run cloud-and-nodes.md#15](../02-phase-1-foundation/cloud-and-nodes.md#15-lock-down-security-groups--firewall-egress) · [allowed-flows.md](../01-architecture/allowed-flows.md) | Unlisted paths blocked |
| 1.6 | Harden worker nodes (patched OS, no SSH, IMDSv2) | Fewer ways to break into the underlying servers | [Run cloud-and-nodes.md#16](../02-phase-1-foundation/cloud-and-nodes.md#16-worker-node--host-hardening-imdsv2-hop-limit-patching) | Nodes pass check |

## 2. Cluster — Control who can access what in Kubernetes

*CKS domains: Cluster Setup & Hardening · Cluster Hardening · Minimize Microservice Vulnerabilities*

| Step | What to do | Plain meaning | Open & apply | Done when |
|---|---|---|---|---|
| 2.1 | Run CIS / NSA scan & keep K8s patched | Automatic health check for known bad settings | [Run baseline-scan.sh](../00-assessment/baseline-scan.sh) · [scheduled-scan-cronjob.yaml](../07-operations/scheduled-scan-cronjob.yaml) | Weekly scan scheduled |
| 2.2 | Give each app its own `ServiceAccount` (token off if unused) | Apps only get an ID card if they really need one | [Edit app-serviceaccount.yaml](../02-phase-1-foundation/manifests/app-serviceaccount.yaml) | No app uses `default` SA |
| 2.3 | Remove `cluster-admin` & `*` wildcards from apps | No app should have "god mode" in the cluster | [Run rbac-review.sh](../02-phase-1-foundation/rbac-review.sh) · [rbac-config-reader.yaml](../examples/kubernetes/rbac-config-reader.yaml) | Report has no unjustified admins |
| 2.4 | Enable Kubernetes API audit logging | Records who read secrets or opened a shell in a pod | [Apply audit-policy.yaml](../02-phase-1-foundation/manifests/audit-policy.yaml) | Logs appear in central store |
| 2.5 | Turn on Pod Security (`warn` first → `enforce: restricted`) | Built-in K8s check that blocks unsafe pods | [Run apply-pod-security.sh](../02-phase-1-foundation/apply-pod-security.sh) · [namespaces.yaml](../01-architecture/namespaces.yaml) | Test bad pod is rejected |
| 2.6 | Add default-deny `NetworkPolicy` + allow only needed paths | Like a firewall inside the cluster | [Apply default-deny.yaml](../02-phase-1-foundation/manifests/default-deny.yaml) · [Run validate-network.sh](../06-validation/validate-network.sh) | Allowed works; others blocked |
| 2.7 | Use HTTPS/TLS (auto-renewed certs) & mTLS if needed | Traffic is encrypted while moving | [Read encryption.md](../examples/kubernetes/encryption.md) | Valid HTTPS everywhere |
| 2.8 | Move passwords/keys out of `.env` into Secret Manager / ESO | Secrets rotate cleanly and don't leak in logs | [Read 03-secrets-management.md](03-secrets-management.md) · [secret-rotation.md](../07-operations/runbooks/secret-rotation.md) | Rotation test passes |
| 2.9 | Add Kyverno in `Audit` → fix issues → `Enforce` | Automatic guardrails on every new deploy | [Run install-kyverno.sh](../03-phase-2-advanced/install-kyverno.sh) · [enforce-policy.sh](../03-phase-2-advanced/enforce-policy.sh) | `PolicyReport` shows 0 fails |

## 3. Container — Limit what a running app can do

*CKS domains: Minimize Microservice Vulnerabilities · Monitoring, Logging & Runtime Security*

| Step | What to do | Plain meaning | Open & apply | Done when |
|---|---|---|---|---|
| 3.1 | Use a small base image & pin version/digest (no `:latest`) | Fewer bugs; same image runs every time | [Apply baseline-policies.yaml](../03-phase-2-advanced/policies/baseline-policies.yaml) | No `:latest` tags left |
| 3.2 | Run as non-root user (e.g. UID `10001`) | If hacked, attacker is not admin inside the container | [Copy secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) | Matches template |
| 3.3 | Drop capabilities, no privilege escalation, `RuntimeDefault` seccomp | Remove dangerous Linux powers the app doesn't need | [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) · [Run validate-pod-security.sh](../06-validation/validate-pod-security.sh) | Passes `restricted` |
| 3.4 | Block `hostNetwork`, `hostPID`, `hostIPC`, `hostPath`, Docker socket | Keep container separated from the host server | [baseline-policies.yaml](../03-phase-2-advanced/policies/baseline-policies.yaml) · [bad-pod.yaml](../06-validation/test-pods/bad-pod.yaml) | Bad pod is rejected |
| 3.5 | Set read-only root filesystem (+ small `/tmp` `emptyDir`) | Attacker can't save malicious tools inside the pod | [Copy secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) | App runs fine in staging |
| 3.6 | Set CPU/memory requests, limits & health probes | One bad pod can't crash the whole node | [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) · [Run ha-check.sh](../04-high-availability/ha-check.sh) | Verified under load |
| 3.7 | *Optional:* sandbox untrusted apps (`RuntimeClass`: gVisor/Kata) | Extra wall between risky code and the server kernel | [Apply runtime-class-sandbox.yaml](../03-phase-2-advanced/runtime-class-sandbox.yaml) | Applied only where needed |
| 3.8 | Install Falco on a small node pool & send alerts to an owner | Security camera that warns on suspicious shells/reads | [Run install-falco.sh](../03-phase-2-advanced/install-falco.sh) · [falco-values.yaml](../03-phase-2-advanced/falco-values.yaml) | Test alert received |

## 4. Code, Supply Chain & Recovery

*CKS domains: Supply Chain Security · Monitoring, Logging & Runtime Security*

| Step | What to do | Plain meaning | Open & apply | Done when |
|---|---|---|---|---|
| 4.1 | Protect `main` branch + require PR review | No one can push broken or unreviewed code to prod | [Check ci-and-app-checklist.md#41](../02-phase-1-foundation/ci-and-app-checklist.md#41-branch-protection-main) | Branch rules enabled |
| 4.2 | Run CI scans on every PR (secrets, code, deps, YAML) | Catch mistakes before merging | [Use secure-ci.yml](../.github/workflows/secure-ci.yml) · [Job overview](../.github/workflows/README.md) | PR checks green |
| 4.3 | Build image **once**, scan it, create SBOM (+ optional Dependency-Track gate) | Keep a list of every package inside your image | [Use secure-ci.yml](../.github/workflows/secure-ci.yml) | SBOM saved per build |
| 4.4 | Sign image (Cosign) & verify signature before deploy (Kyverno) | Cluster only runs images *your* CI built | [Apply verify-image-signature.yaml](../03-phase-2-advanced/policies/verify-image-signature.yaml) | Unsigned image rejected |
| 4.5 | Put only non-secret URLs in `.env`; never log keys/passwords | Stops secrets from leaking in logs or Git | [Check ci-and-app-checklist.md#45](../02-phase-1-foundation/ci-and-app-checklist.md#45-config-env-and-safe-logging) | Review checklist passed |
| 4.6 | Check app API security (auth, input validation, rate limits, idempotency) | Fixes logic bugs that Kubernetes can't see | [Check ci-and-app-checklist.md#46](../02-phase-1-foundation/ci-and-app-checklist.md#46-app-security-checks-owasp-api-security-top-10) | Covered by app tests |
| 4.7 | Test backups/restore, keep incident runbook & track exceptions | Ready to recover fast if something goes wrong | [failure-drills.md](../04-high-availability/failure-drills.md) · [incident-response.md](../07-operations/runbooks/incident-response.md) · [exception-register.csv](../07-operations/exception-register.csv) | Drill & review saved |

---

## Quick FAQ (when you get stuck)
- **A pod failed after turning on `enforce`?** Switch that namespace back to `warn`, read the warning message, fix the pod using [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml), then re-enable `enforce`.
- **An app broke after adding `NetworkPolicy`?** Delete the new allow/deny policy (instant rollback), check which host/port it tried to call, add that exact flow, and re-test.
- **Not sure which step is really passing?** Run [validate-all.sh](../06-validation/validate-all.sh) in staging — it prints `PASS` or `FAIL` for every basic check.
- **Need to allow a temporary exception?** Record the reason, owner, and **expiry date** in [exception-register.csv](../07-operations/exception-register.csv). Never skip silently.
