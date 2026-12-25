# 4C Security Plan (CKS-Aligned)

> **Goal:** a short, reusable plan covering **Cloud → Cluster → Container → Code** in small
> steps, mapped to **CKS (Certified Kubernetes Security Specialist)** domains so it can be
> applied to **any Kubernetes project**. Every step links directly to the file you run or follow.

[← Back to main README](../README.md) · Details: [4C model](01-4c-security-model.md)

```mermaid
flowchart LR
  C1["1 · Cloud<br/>IAM · KMS · VPC · Host"] --> C2["2 · Cluster<br/>CIS · RBAC · TLS · Audit"]
  C2 --> C3["3 · Container<br/>Non-root · Isolation · Falco"]
  C3 --> C4["4 · Code<br/>SAST · SBOM · Sign · Ops"]
```

## 1. Cloud (Infrastructure & host boundary)

*CKS domains: Cluster Setup & Hardening · System Hardening*

| Step | Action | Execute / File | Done when |
|---|---|---|---|
| 1.1 | SSO + MFA for all human access; remove shared/static keys | [cloud-and-nodes.md#11](../02-phase-1-foundation/cloud-and-nodes.md#11-sso-mfa--remove-static-keys) | Access list reviewed |
| 1.2 | Restrict Kubernetes API endpoint (private or IP-allowlisted) | [cloud-and-nodes.md#12](../02-phase-1-foundation/cloud-and-nodes.md#12-restrict-kubernetes-api-endpoint) | Public access off |
| 1.3 | Enable KMS encryption at rest (Secrets, volumes, backups) & cloud audit logs | [cloud-and-nodes.md#13](../02-phase-1-foundation/cloud-and-nodes.md#13-kms-encryption-at-rest--cloud-audit-logs) · [encryption.md](../examples/kubernetes/encryption.md) | Config evidence saved |
| 1.4 | Give each workload its own federated cloud role (IRSA / Pod Identity) | [app-serviceaccount.yaml](../02-phase-1-foundation/manifests/app-serviceaccount.yaml) | Pod reads only its secret |
| 1.5 | Lock down firewall/egress between clusters and external services | [allowed-flows.md](../01-architecture/allowed-flows.md) | Allow/deny test passes |
| 1.6 | Harden worker nodes (minimal patched OS, no public SSH, IMDSv2) | [cloud-and-nodes.md#16](../02-phase-1-foundation/cloud-and-nodes.md#16-worker-node--host-hardening) | Node baseline verified |

## 2. Cluster (Kubernetes control plane & network)

*CKS domains: Cluster Setup & Hardening · Cluster Hardening · Minimize Microservice Vulnerabilities*

| Step | Action | Execute / File | Done when |
|---|---|---|---|
| 2.1 | Run CIS / NSA baseline scan & keep Kubernetes / node versions patched | [baseline-scan.sh](../00-assessment/baseline-scan.sh) · [scheduled-scan-cronjob.yaml](../07-operations/scheduled-scan-cronjob.yaml) | Scan run & scheduled |
| 2.2 | One `ServiceAccount` per app (`automountServiceAccountToken: false` when unused) | [app-serviceaccount.yaml](../02-phase-1-foundation/manifests/app-serviceaccount.yaml) | Verified in Deployment |
| 2.3 | Remove `cluster-admin` and `*` wildcards from app roles | [rbac-review.sh](../02-phase-1-foundation/rbac-review.sh) · [rbac-config-reader.yaml](../examples/kubernetes/rbac-config-reader.yaml) | Review clean |
| 2.4 | Enable **Kubernetes API audit logging** (Secret reads, `exec`, RBAC changes) | [audit-policy.yaml](../02-phase-1-foundation/manifests/audit-policy.yaml) | Logs reach central store |
| 2.5 | Label namespaces with Pod Security (`warn`/`audit` first → `enforce: restricted`) | [apply-pod-security.sh](../02-phase-1-foundation/apply-pod-security.sh) · [namespaces.yaml](../01-architecture/namespaces.yaml) | Bad pod rejected |
| 2.6 | Default-deny `NetworkPolicy` + allow only required flows, DNS, and approved egress | [default-deny.yaml](../02-phase-1-foundation/manifests/default-deny.yaml) · [validate-network.sh](../06-validation/validate-network.sh) | Network test passes |
| 2.7 | **Encryption in transit:** TLS at ingress (auto-renewed certs) & mTLS where required | [encryption.md](../examples/kubernetes/encryption.md) | Valid HTTPS verified |
| 2.8 | Move API keys/tokens **out of `.env` files** into Secret Manager / ESO mounted read-only | [03-secrets-management.md](03-secrets-management.md) · [secret-rotation.md](../07-operations/runbooks/secret-rotation.md) | Rotation test passes |
| 2.9 | Turn on Kyverno in `Audit` → fix violations → `Enforce` (with expiring exceptions) | [install-kyverno.sh](../03-phase-2-advanced/install-kyverno.sh) · [enforce-policy.sh](../03-phase-2-advanced/enforce-policy.sh) | `PolicyReport` clean |

## 3. Container (Runtime & image)

*CKS domains: Minimize Microservice Vulnerabilities · Monitoring, Logging & Runtime Security*

| Step | Action | Execute / File | Done when |
|---|---|---|---|
| 3.1 | Minimal base image, pinned version/digest (never `:latest`) | [baseline-policies.yaml](../03-phase-2-advanced/policies/baseline-policies.yaml) | No `:latest` enforced |
| 3.2 | Run as non-root (`runAsNonRoot: true`, `runAsUser: 10001`) | [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) | Matches template |
| 3.3 | `allowPrivilegeEscalation: false`, `capabilities.drop: [ALL]`, `seccompProfile: RuntimeDefault` | [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) · [validate-pod-security.sh](../06-validation/validate-pod-security.sh) | Passes PSS `restricted` |
| 3.4 | Block `hostNetwork`, `hostPID`, `hostIPC`, `hostPath`, and container socket mounts | [baseline-policies.yaml](../03-phase-2-advanced/policies/baseline-policies.yaml) · [bad-pod.yaml](../06-validation/test-pods/bad-pod.yaml) | Bad pod rejected |
| 3.5 | `readOnlyRootFilesystem: true` + small `emptyDir` for `/tmp` | [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) | Pod runs in staging |
| 3.6 | CPU/memory `requests`/`limits` + health probes (`readiness` / `liveness`) | [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) · [ha-check.sh](../04-high-availability/ha-check.sh) | Verified under load |
| 3.7 | Optional: use `RuntimeClass` sandboxing (gVisor / Kata) for untrusted workloads | [runtime-class-sandbox.yaml](../03-phase-2-advanced/runtime-class-sandbox.yaml) | Applied where needed |
| 3.8 | Deploy Falco on a small pool first, route alerts to an owner | [install-falco.sh](../03-phase-2-advanced/install-falco.sh) · [falco-values.yaml](../03-phase-2-advanced/falco-values.yaml) | Test alert received |

## 4. Code, Supply Chain & Operations

*CKS domains: Supply Chain Security · Monitoring, Logging & Runtime Security*

| Step | Action | Execute / File | Done when |
|---|---|---|---|
| 4.1 | Protect `main` branch + require PR review | [ci-and-app-checklist.md#41](../02-phase-1-foundation/ci-and-app-checklist.md#41-branch-protection-main) | Branch rules active |
| 4.2 | CI checks on every PR (`gitleaks`, `Semgrep`, `Trivy`, `kubeconform`) | [secure-ci.yml](../.github/workflows/secure-ci.yml) · [README](../.github/workflows/README.md) | Pipeline green |
| 4.3 | Build image **once**, scan it, generate CycloneDX SBOM (optional Dependency-Track gate) | [secure-ci.yml](../.github/workflows/secure-ci.yml) | SBOM uploaded per build |
| 4.4 | Sign image with Cosign (OIDC) & verify signature at admission (Kyverno) | [verify-image-signature.yaml](../03-phase-2-advanced/policies/verify-image-signature.yaml) | Unsigned image rejected |
| 4.5 | Keep non-secret URLs in ConfigMap / `.env` var; **never** log secrets, keys, or tokens | [ci-and-app-checklist.md#45](../02-phase-1-foundation/ci-and-app-checklist.md#45-config-env-and-safe-logging) | Review checklist done |
| 4.6 | App checks (OWASP API Top 10): authZ, idempotency, rate limits, replay protection | [ci-and-app-checklist.md#46](../02-phase-1-foundation/ci-and-app-checklist.md#46-app-security-checks-owasp-api-security-top-10) | Covered in app tests |
| 4.7 | Tested backups/restore, incident response runbook, and exception register | [failure-drills.md](../04-high-availability/failure-drills.md) · [incident-response.md](../07-operations/runbooks/incident-response.md) · [exception-register.csv](../07-operations/exception-register.csv) | Drill & review recorded |

## Suggested 4-sprint order

```mermaid
flowchart LR
  S1["Sprint 1<br/>Cloud 1.1–1.3 · CIS 2.1<br/>RBAC 2.2–2.3 · Code 4.1–4.2"] --> S2["Sprint 2<br/>Host 1.6 · Audit 2.4 · PSS 2.5<br/>Container 3.1–3.6 · Secrets 2.8"]
  S2 --> S3["Sprint 3<br/>NetPol 2.6 · TLS 2.7<br/>Cloud 1.4–1.5 · SBOM 4.3"]
  S3 --> S4["Sprint 4<br/>Kyverno 2.9 · Sandbox 3.7 · Falco 3.8<br/>Sign 4.4 · IR & Backups 4.7"]
```

**Rule for every step:** apply in **staging first**, run [validate-all.sh](../06-validation/validate-all.sh), keep a rollback commit ready, and record the evidence.
