# 4C Security Plan (CKS-Aligned)

> **Goal:** a short, reusable plan covering **Cloud → Cluster → Container → Code** in small
> steps, mapped to **CKS (Certified Kubernetes Security Specialist)** domains so it can be
> applied to **any Kubernetes project**.

[← Back to main README](../README.md) · Details: [4C model](01-4c-security-model.md)

```mermaid
flowchart LR
  C1["1 · Cloud<br/>IAM · KMS · VPC · Host"] --> C2["2 · Cluster<br/>CIS · RBAC · TLS · Audit"]
  C2 --> C3["3 · Container<br/>Non-root · Isolation · Falco"]
  C3 --> C4["4 · Code<br/>SAST · SBOM · Sign · Ops"]
```

## 1. Cloud (Infrastructure & host boundary)

*CKS domains: Cluster Setup & Hardening · System Hardening*

| Step | Action | Why it matters | Done when |
|---|---|---|---|
| 1.1 | SSO + MFA for all human access; remove shared/static keys | Stops stolen passwords from owning your cloud accounts | Access list reviewed |
| 1.2 | Restrict Kubernetes API endpoint (private or IP-allowlisted) | Blocks internet brute-force against the cluster API | Public access off |
| 1.3 | Enable KMS encryption at rest (Secrets, volumes, backups) & cloud audit logs | Protects stored secrets and sensitive data | Config evidence saved |
| 1.4 | Give each workload its own federated cloud role (IRSA / Pod Identity) | Stops a compromised pod from reading other services' secrets | Pod reads only its secret |
| 1.5 | Lock down firewall/egress between clusters and external services | Limits external blast radius to required ports only | Allow/deny test passes |
| 1.6 | Harden worker nodes (minimal patched OS, no public SSH, enforce IMDSv2 / block pod metadata access) | Cuts host attack surface & credential theft from node metadata | Node baseline verified |

## 2. Cluster (Kubernetes control plane & network)

*CKS domains: Cluster Setup & Hardening · Cluster Hardening · Minimize Microservice Vulnerabilities*

| Step | Action | Why it matters | Done when |
|---|---|---|---|
| 2.1 | Run CIS / NSA baseline scan & keep Kubernetes / node versions patched | Finds known misconfigs and closes CVEs early | [baseline-scan.sh](../00-assessment/baseline-scan.sh) run & scheduled |
| 2.2 | One `ServiceAccount` per app (`automountServiceAccountToken: false` when unused) | Removes unused API token inside the pod | Verified in Deployment |
| 2.3 | Remove `cluster-admin` and `*` wildcards from app roles | Limits lateral movement inside the cluster | [rbac-review.sh](../02-phase-1-foundation/rbac-review.sh) clean |
| 2.4 | Enable **Kubernetes API audit logging** (Secret reads, `exec`, RBAC changes) | Gives forensic trail of who did what inside the cluster | Logs reach central store |
| 2.5 | Label namespaces with Pod Security (`warn`/`audit` first → `enforce: restricted`) | Blocks privileged/root pods automatically | Bad pod rejected |
| 2.6 | Default-deny `NetworkPolicy` + allow only required flows, DNS, and approved egress | Blocks unexpected east-west traffic | [validate-network.sh](../06-validation/validate-network.sh) passes |
| 2.7 | **Encryption in transit:** TLS at ingress (auto-renewed certs) & mTLS where required | Protects data moving on the wire | Valid HTTPS verified |
| 2.8 | Move API keys/tokens **out of `.env` files** into Secret Manager / ESO mounted read-only | Env vars don't rotate live and can leak in logs/dumps | Rotation test passes |
| 2.9 | Turn on Kyverno in `Audit` → fix violations → `Enforce` (with expiring exceptions) | Enforces policy as code on every deploy | `kubectl get policyreport -A` clean |

## 3. Container (Runtime & image)

*CKS domains: Minimize Microservice Vulnerabilities · Monitoring, Logging & Runtime Security*

| Step | Action | Why it matters | Done when |
|---|---|---|---|
| 3.1 | Minimal base image, pinned version/digest (never `:latest`) | Fewer CVEs, repeatable builds | Policy enforces no `:latest` |
| 3.2 | Run as non-root (`runAsNonRoot: true`, `runAsUser: 10001`) | Limits container-escape impact | Matches [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) |
| 3.3 | `allowPrivilegeEscalation: false`, `capabilities.drop: [ALL]`, `seccompProfile: RuntimeDefault` | Removes Linux super-powers & dangerous syscalls | Passes PSS `restricted` |
| 3.4 | Block `hostNetwork`, `hostPID`, `hostIPC`, `hostPath`, and container socket mounts | Prevents trivial container escape to the node | Enforced by PSS / Kyverno |
| 3.5 | `readOnlyRootFilesystem: true` + small `emptyDir` for `/tmp` | Attacker cannot drop binaries on disk | Pod runs cleanly in staging |
| 3.6 | CPU/memory `requests`/`limits` + health probes (`readiness` / `liveness`) | Prevents resource exhaustion & bad routing | Verified under load |
| 3.7 | Optional: use `RuntimeClass` sandboxing (gVisor / Kata) for untrusted workloads | Adds extra kernel isolation | Applied where needed |
| 3.8 | Deploy Falco on a small pool first, route alerts to an owner | Detects unexpected shells or sensitive file reads | Test alert received |

## 4. Code, Supply Chain & Operations

*CKS domains: Supply Chain Security · Monitoring, Logging & Runtime Security*

| Step | Action | Why it matters | Done when |
|---|---|---|---|
| 4.1 | Protect `main` branch + require PR review | Stops unreviewed code from reaching prod | Branch rules active |
| 4.2 | CI checks on every PR (`gitleaks`, `Semgrep`, `Trivy`, `kubeconform`) | Catches leaked secrets, code flaws, CVEs early | [secure-ci.yml](../.github/workflows/secure-ci.yml) green |
| 4.3 | Build image **once**, scan it, generate CycloneDX SBOM (optional Dependency-Track gate) | Know every package inside prod images | SBOM uploaded per build |
| 4.4 | Sign image with Cosign (OIDC) & verify signature at admission (Kyverno) | Blocks untrusted or tampered images from running | Unsigned image rejected |
| 4.5 | Keep non-secret URLs in ConfigMap / `.env` var; **never** log secrets, keys, or tokens | Stops accidental credential leaks | Code review checklist |
| 4.6 | App checks (OWASP API Top 10): authZ, idempotency, rate limits, replay protection | Kubernetes cannot stop business-logic bugs | Covered in app tests |
| 4.7 | Tested backups/restore, [incident response](../07-operations/runbooks/incident-response.md) runbook, and [exception register](../07-operations/exception-register.csv) | Proves you can recover fast when an alert fires | Drill & review recorded |

## Suggested 4-sprint order

```mermaid
flowchart LR
  S1["Sprint 1<br/>Cloud 1.1–1.3 · CIS 2.1<br/>RBAC 2.2–2.3 · Code 4.1–4.2"] --> S2["Sprint 2<br/>Host 1.6 · Audit 2.4 · PSS 2.5<br/>Container 3.1–3.6 · Secrets 2.8"]
  S2 --> S3["Sprint 3<br/>NetPol 2.6 · TLS 2.7<br/>Cloud 1.4–1.5 · SBOM 4.3"]
  S3 --> S4["Sprint 4<br/>Kyverno 2.9 · Sandbox 3.7 · Falco 3.8<br/>Sign 4.4 · IR & Backups 4.7"]
```

**Rule for every step:** apply in **staging first**, run [validate-all.sh](../06-validation/validate-all.sh), keep a rollback commit ready, and record the evidence.
