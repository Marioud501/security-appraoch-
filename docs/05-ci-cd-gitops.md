# CI/CD and GitOps

> **In one sentence:** CI tests and scans, builds the image **once**, signs it; GitOps deploys
> that exact digest; the cluster refuses anything not signed by your pipeline.

[← Back to main README](../README.md)

## End-to-end flow

```mermaid
sequenceDiagram
  participant Dev as Developer
  participant Git as Git
  participant CI as CI runner
  participant Reg as Registry
  participant CD as Argo CD
  participant Adm as Admission
  participant K8s as Cluster
  Dev->>Git: Pull request + review
  Git->>CI: Run checks (no deploy credentials)
  CI->>CI: Secrets · SAST · deps · image scan
  CI->>Reg: Push image by digest, sign, attach SBOM
  CI->>Git: PR to update digest in GitOps repo
  CD->>K8s: Apply approved revision
  K8s->>Adm: Admit pod?
  Adm->>Reg: Verify signature + policy
  Adm-->>K8s: Allow or deny
```

## The CI workflow

File: [secure-ci.yml](../.github/workflows/secure-ci.yml) ·
Short job overview: [.github/workflows/README.md](../.github/workflows/README.md). Runs on an isolated self-hosted runner
with `gitleaks`, `semgrep`, `trivy`, `syft`, `kubeconform`, `cosign` and Docker installed.

```mermaid
flowchart LR
  subgraph C["Job 1: checks (every PR)"]
    C1["Checkout"] --> C2["Secrets<br/>(gitleaks)"] --> C3["SAST<br/>(Semgrep)"]
    C3 --> C4["Deps & config<br/>(Trivy)"] --> C5["YAML schemas<br/>(kubeconform)"]
  end
  subgraph B["Job 2: build-and-scan (if Dockerfile)"]
    B1["Build once"] --> B2["Image scan<br/>(Trivy)"] --> B3["SBOM<br/>(Syft)"]
  end
  subgraph P["Job 3: publish-and-sign (main only)"]
    P1["AWS OIDC"] --> P2["Push to ECR"] --> P3["Sign & verify"]
  end
  C --> B --> P
```

| Step | What it catches |
|---|---|
| Secret scan (gitleaks) | Committed passwords/keys — rotate any real one found |
| SAST (Semgrep) | Common insecure code patterns |
| Manifest schema (kubeconform) | Malformed Kubernetes YAML |
| Filesystem scan (Trivy) | Vulnerable dependencies, misconfigurations |
| Image scan + SBOM | CVEs in the real image; component inventory |
| Publish + sign (main only) | Only protected `main` may push and sign via short-lived OIDC |

**Setup:** set repository variables `AWS_ECR_PUBLISH_ROLE_ARN`, `AWS_REGION`, `ECR_REPOSITORY`;
restrict the AWS trust policy to this repo, workflow and branch; give the role push/pull on one
ECR repository only. The publish job is skipped when there is no root `Dockerfile`.

Manual verification:

```bash
cosign verify "$IMAGE_DIGEST" \
  --certificate-identity="https://github.com/<org>/<repo>/.github/workflows/secure-ci.yml@refs/heads/main" \
  --certificate-oidc-issuer="https://token.actions.githubusercontent.com"
```

> Signing alone does not block anything. Enforce signature verification at **cluster admission**.

## GitOps

Files: [argocd-application.yaml](../examples/gitops/argocd-application.yaml),
[promotion notes](../examples/gitops/README.md).

```mermaid
flowchart LR
  PR["Reviewed PR<br/>updates digest"] --> Repo["Protected GitOps repo"]
  Repo --> Argo["Argo CD<br/>restricted AppProject"] --> Adm["Admission checks"] --> K8s["Cluster"]
  K8s -. "unhealthy → git revert" .-> Repo
```

Rollout order: namespaces + labels → RBAC → hardened workloads in staging → watch Pod Security
warnings → NetworkPolicies → admission in Audit → signature verification → enforce per
namespace. Roll back with a reviewed revert commit. CI never holds cluster-admin credentials.
