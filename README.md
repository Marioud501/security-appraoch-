# Kubernetes Security Approach (FinTech SaaS)

A practical, step-by-step guide to securing Kubernetes for a **B2B FinTech SaaS platform** where
clients integrate via **web GUI and API**, create digital wallets, and execute transactions — written so that
**anyone** (developer, ops, manager) can follow it, not only security specialists.

> **New here?** Find your role below, or follow the [Quick start](#quick-start-in-6-steps).
> Every guide starts with a one-sentence summary and a diagram.
>
> **How this repo is organised:** `docs/` explains *what and why*; `00-assessment/`–`07-operations/`
> are the *step-by-step folders you actually run*; `examples/` holds copy-ready templates.

## Start here for your role

| Your role | Read first | Do first |
|---|---|---|
| **Manager / Lead** | [The whole approach](#the-whole-approach-on-one-page) · [Implementation roadmap](05-implementation-roadmap/README.md) | Assign owners in [00-assessment/owners-template.md](00-assessment/owners-template.md) |
| **Developer** | [CI/CD and GitOps](docs/05-ci-cd-gitops.md) · [Secrets](docs/03-secrets-management.md) | Make your app pass [secure-deployment.yaml](examples/kubernetes/secure-deployment.yaml) |
| **Platform / DevOps / SRE** | [Kubernetes controls](docs/04-kubernetes-controls.md) · [00-assessment](00-assessment/README.md) | Run the folders `00-` through `07-` in order |
| **Compliance / Auditor** | [Security standards](docs/standards/README.md) · [PCI DSS](docs/standards/pci-dss.md) | Confirm scope in [data-flow-template.md](00-assessment/data-flow-template.md) |

## Execution folders (run in order)

| Folder | What you do there | Main script / file |
|---|---|---|
| [00-assessment/](00-assessment/README.md) | Inventory, data flow, baseline scans — **no changes** | `inventory.sh`, `baseline-scan.sh`, `risk-register.csv` |
| [01-architecture/](01-architecture/README.md) | Define zones, allowed traffic flows, and decisions | `namespaces.yaml`, `allowed-flows.md` |
| [02-phase-1-foundation/](02-phase-1-foundation/README.md) | Harden RBAC, ServiceAccounts, Pod Security, network, secrets, CI | `rbac-review.sh`, `apply-pod-security.sh` |
| [03-phase-2-advanced/](03-phase-2-advanced/README.md) | Add Kyverno policies, image signing, Falco, DAST | `install-kyverno.sh`, `install-falco.sh` |
| [04-high-availability/](04-high-availability/README.md) | Ensure security controls cannot cause downtime | `ha-check.sh`, `failure-drills.md` |
| [05-implementation-roadmap/](05-implementation-roadmap/README.md) | Timeline, ticket template, importable backlog | `backlog.csv`, `ticket-template.md` |
| [06-validation/](06-validation/README.md) | Prove allowed things work and forbidden things are blocked | `validate-all.sh` |
| [07-operations/](07-operations/README.md) | Weekly scans, access reviews, rotation and incident runbooks | `scheduled-scan-cronjob.yaml`, `runbooks/` |

## Concept guides (`docs/`)

| Guide | Read it when you want to… |
|---|---|
| [1. The 4C security model](docs/01-4c-security-model.md) | Understand the big picture (Cloud, Cluster, Container, Code) |
| [2. Roadmap (overview)](docs/02-roadmap.md) | Understand Stages 0–4 before running `00-`–`07-` |
| [3. Secrets](docs/03-secrets-management.md) | Store, deliver and rotate passwords and keys |
| [4. Kubernetes controls](docs/04-kubernetes-controls.md) | Copy hardened YAML for namespaces, RBAC, pods, network |
| [5. CI/CD and GitOps](docs/05-ci-cd-gitops.md) | Scan, sign and deploy images safely |
| [6. 4C CKS action plan (Tech Lead)](docs/06-4c-cks-action-plan.md) | Short 4-sprint Cloud/Cluster/Container/Code plan aligned with CKS |
| [7. Security standards](docs/standards/README.md) | Apply CIS, PCI DSS, NSA, NIST, ISO/SOC 2 — and **assign** them in Kubernetes |

## The whole approach on one page

```mermaid
flowchart LR
  subgraph B["1 · BUILD"]
    direction TB
    PR["Reviewed change"] --> CI["CI checks<br/>secrets · code · deps"]
    CI --> Img["Image built once,<br/>scanned, signed"]
  end
  subgraph D["2 · DEPLOY"]
    direction TB
    Git["GitOps repo<br/>(approved digest)"] --> Adm["Admission checks<br/>signature · pod policy"]
  end
  subgraph R["3 · RUN & WATCH"]
    direction TB
    Pods["Hardened pods<br/>own identity · limited network"] --> Obs["Logs · audit · alerts"]
    Obs --> Owner["Owner responds"]
  end
  Img --> Git
  Adm --> Pods
  Owner -. "lessons improve code & policy" .-> PR
```

1. **Build:** every change is reviewed and scanned; the image is built once and signed.
2. **Deploy:** Git says what should run; the cluster rejects anything unsigned or unsafe.
3. **Run & watch:** pods run with minimum privileges, can only talk to approved services, and
   every important event reaches a named owner.

## Key words (glossary)

| Term | Plain meaning |
|---|---|
| **Namespace** | A folder inside the cluster that groups an app's resources |
| **Pod** | A running copy of your application |
| **RBAC** | Rules for *who* may do *what* in Kubernetes |
| **ServiceAccount** | The identity a pod uses (like a username for apps) |
| **NetworkPolicy** | A firewall rule between pods |
| **Pod Security Standards** | Built-in safety levels for pods: `privileged`, `baseline`, `restricted` |
| **Admission control** | A gatekeeper that checks every object before it is created (e.g. Kyverno) |
| **Image digest** | A fingerprint (`@sha256:…`) that guarantees the exact image |
| **SBOM** | A list of every component inside an image |
| **GitOps** | Git holds the desired state; a tool (Argo CD) makes the cluster match it |
| **CIS Benchmark** | A detailed checklist of secure settings |
| **PCI DSS** | Mandatory rules for systems that handle payment cards |
| **Scope** | Which systems a standard applies to |
| **CDE** | Cardholder Data Environment — systems that store, process, or transmit card data |
| **QSA** | Qualified Security Assessor — independent auditor certified for PCI DSS |
| **AOC** | Attestation of Compliance — signed proof that a cloud provider/company meets PCI DSS |
| **CNI** | Container Network Interface — the cluster plugin that handles pod networking (and enforces NetworkPolicy) |
| **PDB** | PodDisruptionBudget — protects a minimum number of pods during maintenance |
| **ESO / CSI** | External Secrets Operator / Container Storage Interface — tools that fetch secrets from a cloud secret manager |
| **IRSA / OIDC** | Short-lived identity federation so pods and CI never need static cloud keys |
| **KMS** | Key Management Service — manages encryption keys in the cloud |
| **SAST / DAST** | Static / Dynamic Application Security Testing — scan source code / scan a running app |
| **IaC** | Infrastructure as Code — defining cloud resources in reviewed files (e.g. Terraform/OpenTofu) |
| **SLO** | Service Level Objective — agreed uptime or speed target |
| **mTLS** | Mutual TLS — both sides of a connection prove their identity with certificates |

## Quick start in 6 steps

```mermaid
flowchart LR
  S1["1 Inventory"] --> S2["2 Assign standards"] --> S3["3 Baseline scan"]
  S3 --> S4["4 Harden basics"] --> S5["5 Secure pipeline"] --> S6["6 Monitor + repeat"]
  S6 -.-> S3
```

| Step | What to do | Guide | Done when |
|---|---|---|---|
| 1. Inventory | List clusters, namespaces, owners and where card data flows. Change nothing yet. | [Roadmap · Stage 0](docs/02-roadmap.md#stage-0--inventory-no-infrastructure-changes) | Every namespace has an owner |
| 2. Assign standards | Decide which standards apply to each namespace and label it | [How to assign a standard](docs/standards/README.md#how-to-assign-a-standard) | `kubectl get ns --show-labels` shows compliance labels |
| 3. Baseline scan | Run CIS / NSA scans, record Pass/Fail with owners | [CIS guide](docs/standards/cis-benchmarks.md) | Risk register approved |
| 4. Harden basics | Pod Security labels, own ServiceAccount, hardened pods, default-deny network, secrets as files | [Kubernetes controls](docs/04-kubernetes-controls.md) | Staging passes allowed **and** denied tests |
| 5. Secure pipeline | Secret/code/image scanning, sign images, deploy via GitOps, verify at admission | [CI/CD and GitOps](docs/05-ci-cd-gitops.md) | Unsigned image is rejected |
| 6. Monitor + repeat | Audit logs, alerts, rotation tests, re-scan on a schedule | [Roadmap · Stage 3–4](docs/02-roadmap.md#stage-3--advanced-controls-only-after-stage-2-passes) | Alerts reach an owner; evidence stored |

## Golden rules

1. **Look before you change.** Write "unknown" instead of guessing.
2. **Staging first.** Write the expected result and the rollback before touching production.
3. **Warn, then enforce.** Every policy starts in audit/warn mode.
4. **Least privilege everywhere.** Each app gets its own identity with only what it needs.
5. **No secrets in Git, images or logs.** Ever.
6. **Evidence or it didn't happen.** Keep scan reports and approvals.
7. **A scan is not compliance.** Your compliance owner/QSA decides PCI scope.

## Example files

| File | What it shows |
|---|---|
| [secure-deployment.yaml](examples/kubernetes/secure-deployment.yaml) | Hardened pod: non-root, read-only, no capabilities, short-lived token, secret as file |
| [rbac-config-reader.yaml](examples/kubernetes/rbac-config-reader.yaml) | Narrow, namespaced RBAC |
| [network-policy.yaml](examples/kubernetes/network-policy.yaml) | Default deny + DNS allow |
| [encryption.md](examples/kubernetes/encryption.md) | Encryption at rest and in transit |
| [namespace-compliance-labels.yaml](examples/standards/namespace-compliance-labels.yaml) | Assigning standards to namespaces |
| [kyverno-pci-policies.yaml](examples/standards/kyverno-pci-policies.yaml) | Policies that apply only to PCI namespaces |
| [argocd-application.yaml](examples/gitops/argocd-application.yaml) · [GitOps notes](examples/gitops/README.md) | Restricted GitOps deployment |
| [secure-ci.yml](.github/workflows/secure-ci.yml) | Scan, build, sign and verify pipeline |

All examples use placeholders (`<namespace>`, `example.com`, …). Replace them and check API
versions against your cluster before use.

## Limits of this guide

Kubernetes controls reduce exposure but do **not** replace application security: wallet
authorisation, transaction integrity, idempotency, replay protection, API authentication and
rate limiting must be designed and tested in the application (see OWASP ASVS / API Top 10).
