# 4C Security Plan for Backend Tech Lead (CKS-Aligned)

> **Goal:** a short, actionable plan covering **Cloud → Cluster → Container → Code** in small
> steps, mapped to **CKS (Certified Kubernetes Security Specialist)** domains so the backend team
> can apply them directly to our FinTech SaaS (`Web GUI → backend-svc → Cloud 2 integration server`).

[← Back to main README](../README.md) · Details: [4C model](01-4c-security-model.md)

```mermaid
flowchart LR
  C1["1 · Cloud<br/>IAM · KMS · VPC · Audit"] --> C2["2 · Cluster<br/>RBAC · PSS · NetPol · Audit"]
  C2 --> C3["3 · Container<br/>Non-root · RO FS · Scan · Falco"]
  C3 --> C4["4 · Code<br/>Secrets · SAST · SBOM · Sign"]
```

## 1. Cloud (Infrastructure boundary)

*CKS domain: Cluster Setup & Hardening · System Hardening*

| Step | Action | Why it matters | Done when |
|---|---|---|---|
| 1.1 | SSO + MFA for all human access; remove shared/static keys | Stops stolen passwords from owning Cloud 1 or Cloud 2 | Access list reviewed |
| 1.2 | Restrict Kubernetes API endpoint (private or IP-allowlisted) | Blocks internet brute-force against the cluster API | Public access off |
| 1.3 | Enable KMS encryption at rest (Secrets, volumes, backups) & audit logs | Protects stored signing keys and wallet data | Config evidence saved |
| 1.4 | Give `backend-svc` its own federated cloud role (IRSA / Pod Identity) | Stops a compromised pod from reading other services' secrets | Pod reads only its secret |
| 1.5 | Lock down firewall/egress between Cloud 1 (`backend-svc`) and Cloud 2 (integration server) | Limits cross-cloud blast radius to HTTPS 443 only | Allow/deny test passes |

## 2. Cluster (Kubernetes control plane & network)

*CKS domains: Cluster Hardening · Minimize Microservice Vulnerabilities*

| Step | Action | Why it matters | Done when |
|---|---|---|---|
| 2.1 | One `ServiceAccount` per app (`automountServiceAccountToken: false` for `backend-svc`) | Removes unused API token inside the pod | Verified in Deployment |
| 2.2 | Remove `cluster-admin` and `*` wildcards from app roles | Limits lateral movement inside the cluster | [rbac-review.sh](../02-phase-1-foundation/rbac-review.sh) clean |
| 2.3 | Label namespaces with Pod Security (`warn`/`audit` first → `enforce: restricted`) | Blocks privileged/root pods automatically | Bad pod rejected |
| 2.4 | Default-deny `NetworkPolicy` + allow only `web-gui → backend-svc`, DNS, and Cloud 2 HTTPS 443 | Blocks unexpected east-west traffic | [validate-network.sh](../06-validation/validate-network.sh) passes |
| 2.5 | Move API keys/tokens **out of `.env` files** into Secret Manager / ESO mounted read-only | Env vars don't rotate live and can leak in logs/dumps | Rotation test passes |
| 2.6 | Turn on Kyverno in `Audit` → fix violations → `Enforce` | Enforces policy as code on every deploy | `kubectl get policyreport -A` clean |

## 3. Container (Runtime & image)

*CKS domains: Minimize Microservice Vulnerabilities · Monitoring, Logging & Runtime Security*

| Step | Action | Why it matters | Done when |
|---|---|---|---|
| 3.1 | Minimal base image, pinned version/digest (never `:latest`) | Fewer CVEs, repeatable builds | Policy enforces no `:latest` |
| 3.2 | Run as non-root (`runAsNonRoot: true`, `runAsUser: 10001`) | Limits container-escape impact | Matches [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) |
| 3.3 | `allowPrivilegeEscalation: false`, `capabilities.drop: [ALL]`, `seccompProfile: RuntimeDefault` | Removes Linux super-powers & dangerous syscalls | Passes PSS `restricted` |
| 3.4 | `readOnlyRootFilesystem: true` + small `emptyDir` for `/tmp` | Attacker cannot drop binaries on disk | Pod runs cleanly in staging |
| 3.5 | CPU/memory `requests`/`limits` + health probes (`readiness` / `liveness`) | Prevents resource exhaustion & bad routing | Verified under load |
| 3.6 | Deploy Falco on a small pool first, route alerts to an owner | Detects unexpected shells or sensitive file reads | Test alert received |

## 4. Code (Build, supply chain & app)

*CKS domain: Supply Chain Security*

| Step | Action | Why it matters | Done when |
|---|---|---|---|
| 4.1 | Protect `main` branch + require PR review | Stops unreviewed code from reaching prod | Branch rules active |
| 4.2 | CI checks on every PR (`gitleaks`, `Semgrep`, `Trivy`, `kubeconform`) | Catches leaked secrets, code flaws, CVEs early | [secure-ci.yml](../.github/workflows/secure-ci.yml) green |
| 4.3 | Build image **once**, scan it, generate CycloneDX SBOM (optional Dependency-Track gate) | Know every package inside prod images | SBOM uploaded per build |
| 4.4 | Sign image with Cosign (OIDC) & verify signature at admission (Kyverno) | Blocks untrusted or tampered images from running | Unsigned image rejected |
| 4.5 | Keep integration **URL** in ConfigMap / `.env` var; **never** log secrets, keys, or tokens | Stops accidental credential leaks | Code review checklist |
| 4.6 | App checks (OWASP API Top 10): authZ, idempotency, rate limits, replay protection | Kubernetes cannot stop business-logic bugs | Covered in backend tests |

## Suggested 4-sprint order for the team

```mermaid
flowchart LR
  S1["Sprint 1<br/>Cloud 1.1–1.3 · Code 4.1–4.2<br/>RBAC 2.1–2.2"] --> S2["Sprint 2<br/>Container 3.1–3.5<br/>PSS 2.3 · Secrets 2.5"]
  S2 --> S3["Sprint 3<br/>NetPol 2.4 · Cloud 1.4–1.5<br/>SBOM 4.3"]
  S3 --> S4["Sprint 4<br/>Kyverno 2.6 · Sign 4.4<br/>Falco 3.6 · Drills"]
```

**Rule for every step:** apply in **staging first**, run [validate-all.sh](../06-validation/validate-all.sh), keep a rollback commit ready, and record the evidence.
