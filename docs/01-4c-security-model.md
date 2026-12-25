# The 4C security model

> **In one sentence:** Kubernetes security is four layers — **Cloud → Cluster → Container →
> Code** — and each layer must limit the damage if another layer fails.

[← Back to main README](../README.md)

## The picture

```mermaid
flowchart TB
  Cloud["☁️ CLOUD<br/>accounts · network · encryption keys · managed Kubernetes"]
  Cluster["⎈ CLUSTER<br/>who can use the API · RBAC · admission · NetworkPolicy · audit"]
  Container["📦 CONTAINER<br/>trusted image · non-root · no extra privileges · limits"]
  Code["💻 CODE<br/>reviewed source · dependencies · secrets · build evidence"]
  Cloud --> Cluster --> Container --> Code
  Code -. "findings make better images" .-> Container
  Container -. "least privilege limits" .-> Cluster
  Cluster -. "workload identity limits" .-> Cloud
```

Think of it like a building: Cloud is the fence, Cluster is the building door and rooms,
Container is the locked cabinet, Code is what is inside the cabinet. A burglar who gets past
one lock should still meet the next one.

## Layer by layer

| Layer | What it protects | Main controls | Example tool | Done when… |
|---|---|---|---|---|
| Cloud | Accounts, networks, keys, the cluster control plane | SSO + MFA, least-privilege roles, private API endpoint, KMS encryption, audit logs | OpenTofu / Terraform with plan review | Access review done, API endpoint not public, audit logs arrive |
| Cluster | The Kubernetes API and traffic between pods | RBAC, one ServiceAccount per app, Pod Security Admission, NetworkPolicy, audit | kube-bench, Kyverno, `kubectl auth can-i` | No wildcard RBAC, namespaces labelled, default-deny network |
| Container | What a running process can do | Non-root, drop capabilities, read-only filesystem, seccomp, resource limits | Trivy, Syft, Cosign | Images scanned, signed, and run with the hardened template |
| Code | Source, dependencies, release integrity | Branch protection, secret scan, SAST, SBOM, sign + verify | Semgrep, gitleaks, GitHub Actions | CI blocks leaked secrets and critical CVEs |

## 1. Cloud

```mermaid
flowchart LR
  People["Operators / CI"] --> IdP["SSO + MFA"]
  IdP --> Roles["Scoped, short-lived roles"]
  Pod["Pod workload identity"] --> Roles
  Roles --> Infra["Network · cluster · nodes · registry"]
  Keys["KMS keys"] --> Data["Disks · secrets · backups"]
  Infra --> Audit["Cloud audit logs"] --> Alert["Owner gets alert"]
```

**Steps:** inventory accounts and clusters → require SSO/MFA → remove shared or static keys →
give CI and pods their own narrow roles → separate prod from non-prod → restrict the cluster
API endpoint → encrypt storage and Secrets with KMS → turn on audit logs → manage it all as
reviewed IaC.

**Example:** a reporting pod needs one bucket. Federate its ServiceAccount to a cloud role that
can only read that bucket (AWS IRSA / EKS Pod Identity, Azure Workload Identity, GKE Workload
Identity). Test: it reads that bucket, cannot list others, cannot change IAM.

| Provider | Identity | Network | Keys | Audit |
|---|---|---|---|---|
| AWS | IAM, IRSA / Pod Identity | VPC, security groups | KMS | CloudTrail |
| Azure | Entra ID, Workload Identity | VNet, NSG | Key Vault | Activity Log / Monitor |
| GCP | IAM, Workload Identity | VPC, firewall | Cloud KMS | Cloud Audit Logs |

## 2. Cluster

```mermaid
flowchart LR
  Who["Human / GitOps"] --> AuthN["Authentication"] --> RBAC["RBAC: what may they do?"]
  RBAC --> API["Kubernetes API"]
  Manifest["Reviewed manifest"] --> Adm["Admission: is this pod safe?"] --> API
  API --> Pod["Pod with its own ServiceAccount"]
  Pod --> NP["NetworkPolicy: allowed paths only"]
  API --> Audit["Audit log"]
```

**Steps:** remove wildcard RBAC → one ServiceAccount per app → disable token mount when the app
does not call the API → label namespaces with Pod Security (warn first, then enforce) →
default-deny NetworkPolicy plus explicit allows → audit logging → test allowed **and** denied.

Details and YAML: [Kubernetes controls](04-kubernetes-controls.md).

## 3. Container

```mermaid
flowchart LR
  Base["Minimal base image"] --> Build["Build once"] --> Scan["Scan + SBOM"]
  Scan --> Reg["Registry, immutable digest"] --> Run["Run non-root, restricted"]
  Run --> Detect["Runtime monitoring"] --> Fix["Patch, rebuild"] --> Build
```

**Steps:** maintained minimal base → non-root → `allowPrivilegeEscalation: false` →
`capabilities.drop: [ALL]` → `seccompProfile: RuntimeDefault` → read-only root filesystem →
requests/limits and probes → no privileged / hostPath / host namespaces → scan and rebuild on
a schedule. Template: [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml).

## 4. Code

```mermaid
flowchart LR
  PR["Pull request"] --> Review["Peer review"] --> CI["CI: secrets · SAST · deps"]
  CI --> Art["Build image once"] --> Ev["SBOM · scan · signature"]
  Ev --> Git["GitOps uses same digest"] --> Adm["Admission verifies"]
```

**Steps:** protect branches → require review → minimum CI permissions → short-lived cloud
federation instead of stored keys → scan secrets, code, dependencies, images → expiring
exceptions with owners → SBOM, sign, verify. Details: [CI/CD and GitOps](05-ci-cd-gitops.md).

## Why layers matter — a worked example

A vulnerable payment API is exploited (Code fails). Because the container runs non-root with no
capabilities (Container), the attacker cannot escape. Because the pod has no API token and a
NetworkPolicy (Cluster), they cannot reach the ledger. Because the pod's cloud role reads one
secret only (Cloud), they cannot read others. **One failure ≠ breach.**
