# Roadmap: how to roll out security step by step

> **In one sentence:** first *look*, then *measure*, then *fix the basics*, then *add advanced
> tools*, then *keep testing* — never change production before testing in staging.
>
> **Concept vs execution:** this page explains *why* each stage exists. To actually run it, use
> the numbered folders:
> [00-assessment](../00-assessment/README.md) ·
> [01-architecture](../01-architecture/README.md) ·
> [02-phase-1-foundation](../02-phase-1-foundation/README.md) ·
> [03-phase-2-advanced](../03-phase-2-advanced/README.md) ·
> [04-high-availability](../04-high-availability/README.md) ·
> [05-implementation-roadmap](../05-implementation-roadmap/README.md) ·
> [06-validation](../06-validation/README.md) ·
> [07-operations](../07-operations/README.md).

[← Back to main README](../README.md)

```mermaid
flowchart LR
  S0["Stage 0<br/>Inventory<br/>(no changes)"] --> S1["Stage 1<br/>Baseline<br/>CIS + risks"]
  S1 --> S2["Stage 2<br/>Foundation<br/>hardening"]
  S2 --> S3["Stage 3<br/>Advanced<br/>controls"]
  S3 --> S4["Stage 4<br/>Resilience +<br/>continuous review"]
  S4 -. "re-assess after big changes" .-> S1
```

Every stage ends with a **gate**: the owner accepts the evidence before the next stage begins.
"Done" means *evidence exists*, not "we configured something".

## Rules that apply to every change

1. Know what is deployed and who owns it before changing it. Write "unknown" when unknown.
2. Prioritise by real risk: internet exposure, card/wallet data, privilege, blast radius.
3. Test in non-production, write the expected result first, and have a rollback plan.
4. A managed cloud (EKS/AKS/GKE) does **not** secure your workloads, identities or network for you.
5. Standards (CIS, PCI DSS…) are checklists to assess against — see [standards](standards/README.md).

---

## Stage 0 — Inventory (no infrastructure changes)

```mermaid
flowchart LR
  Owners["Name owners"] --> Assets["List clusters, accounts,<br/>networks, registries"]
  Assets --> Data["Trace card / wallet<br/>data flows"]
  Data --> Access["List identities, secrets,<br/>CI, GitOps"]
  Access --> Map["System map +<br/>unknowns register"]
```

| Step | Work | Evidence |
|---|---|---|
| 0.1 | Name business, platform, app, compliance and incident owners | Owner list / RACI |
| 0.2 | List cloud accounts, regions, clusters, versions, node pools, VPCs, ingress/egress, API endpoint access | Architecture inventory |
| 0.3 | List non-Kubernetes Docker hosts: OS, runtime, access, image sources | Per-host inventory |
| 0.4 | Trace cardholder and wallet data: entry, storage, logs, backups, third parties | Data-flow diagram approved by compliance |
| 0.5 | List Git repos, CI, Argo CD projects, registries, secret stores, monitoring | Access/tool inventory (no secret values) |
| 0.6 | Record criticality, SLOs, maintenance windows, recovery methods | Service catalogue |

Read-only starter commands:

```bash
kubectl version
kubectl get nodes -o wide
kubectl get namespaces --show-labels
kubectl get deployments,statefulsets,daemonsets -A
kubectl get roles,rolebindings -A
kubectl get clusterroles,clusterrolebindings
kubectl get networkpolicies -A
kubectl get pods -A -o custom-columns='NS:.metadata.namespace,NAME:.metadata.name,SA:.spec.serviceAccountName,HOSTNET:.spec.hostNetwork,PRIV:.spec.containers[*].securityContext.privileged'
```

**Gate:** owners confirm the map; every unknown has an owner and date; compliance owns PCI scope.

## Stage 1 — Baseline and prioritised gaps

```mermaid
flowchart LR
  Pick["Pick benchmark versions"] --> Scan["Run safe scans<br/>(kube-bench, kubescape)"]
  Scan --> Classify["Pass / Fail / N/A /<br/>Requires Investigation"]
  Classify --> Rank["Rank by risk"] --> Backlog["Risk register +<br/>small tickets"]
```

1. Choose the CIS benchmark matching your Kubernetes version and platform — [CIS guide](standards/cis-benchmarks.md).
2. Run read-only scans; get managed control-plane evidence from the cloud provider.
3. Review IAM, RBAC, network exposure, pod settings, secrets, images, logging, CI permissions.
4. Record each result with evidence, owner, severity and retest date ([risk record template](#templates)).
5. Escalate exposed credentials or exploitable criticals through incident response immediately.

**Gate:** risk owners approve the backlog; each change type has a staging environment and rollback.

## Stage 2 — Foundation hardening

```mermaid
flowchart TB
  A["2.1 Cloud identity + network"] --> B["2.2 RBAC + ServiceAccounts"]
  B --> C["2.3 Pod security"] --> D["2.4 Network segmentation"]
  D --> E["2.5 Secrets + card data"] --> F["2.6 Images + Docker hosts"]
  F --> G["2.7 CI foundation"]
```

| # | Area | Key actions | Validate | Rollback |
|---|---|---|---|---|
| 2.1 | Cloud & cluster identity/network | Map every human, CI job, node, controller and pod to an identity; remove unused roles; IRSA/Pod Identity per workload; restrict API endpoint; KMS + audit logs | Pod works with own identity; cannot read others' secrets | Restore previous policy revision |
| 2.2 | RBAC | Remove wildcards and stale cluster-admin; one SA per app; token automount off when unused; restrict Argo CD projects | `kubectl auth can-i` positive and negative tests | Revert via GitOps; never remove the last admin path |
| 2.3 | Pod security | PSA `warn`/`audit` → fix workloads → `enforce` per namespace; hardened `securityContext`; requests/limits | Compliant pod admitted, non-compliant rejected | Revert namespace label for that namespace only |
| 2.4 | Network | Map real flows; confirm CNI enforces policy; default-deny + explicit allows incl. DNS | Allowed path works, others blocked | Revert the new policy revision |
| 2.5 | Secrets & card data | Scope secret access per workload; encryption at rest; rotation test; no card data in logs or non-prod | Rotation in staging succeeds; old credential fails | See [secrets guide](03-secrets-management.md) |
| 2.6 | Images & Docker hosts | Minimal base, non-root, patch cadence, immutable registry tags; no privileged containers or Docker socket mounts | Scan clean or exceptions approved | Redeploy previous digest |
| 2.7 | CI | Minimum token permissions, protected branches, pinned actions, secret/dependency/SAST/image scans | PR with leaked secret fails | Report-only mode while tuning |

**Gate:** critical/high findings fixed or formally risk-accepted; owners can operate the controls.

## Stage 3 — Advanced controls (only after Stage 2 passes)

```mermaid
flowchart LR
  Adm["One admission engine<br/>(Kyverno or Gatekeeper)"] --> Sign["SBOM + Cosign<br/>signing + verify"]
  Sign --> Falco["Runtime detection<br/>(Falco)"] --> DAST["DAST (OWASP ZAP)<br/>non-prod"]
  DAST --> Map["Map controls to<br/>PCI DSS / NIST / ISO"]
```

1. **Admission:** evaluate Kyverno vs Gatekeeper in staging; pick **one**; start in `Audit` mode; enforce one rule at a time.
2. **Supply chain:** Syft SBOM + Cosign signature in CI; verify signer identity at admission. Signing without verification protects nothing.
3. **Runtime:** Falco on a small node pool first; check kernel support, overhead, alert routing.
4. **DAST:** OWASP ZAP against authorised non-production targets with test accounts.
5. **Standards mapping:** map controls to the standards that apply — [how to assign a standard](standards/README.md#how-to-assign-a-standard).

## Stage 4 — Resilience and continuous improvement

Test in staging, with owners and recovery steps ready:

| Scenario | Expected result |
|---|---|
| Zone or node loss | Pods reschedule within SLO |
| Eviction during rollout | PDB keeps required replicas |
| NetworkPolicy blocks a dependency | Alert names the flow; revert restores it |
| Admission webhook down | Documented fail-open/closed behaviour happens |
| Falco missing on new node | Coverage alert fires |
| Secret rotation fails | Failure visible; old credential valid only during overlap |
| Registry or CI down | Running workloads unaffected; deploys pause safely |

Review posture, exceptions, CIS results and PCI scope on a fixed cadence and after major changes.

---

## Templates

**Ticket**

```text
Title:
Environment / service:
4C layer and standard control (e.g. CIS 5.1.1, PCI DSS 7.2):
Risk and threat scenario:
Current evidence:
Change steps:
Staging validation and expected result:
Production rollout and monitoring:
Rollback:
Owner / approver:
Completion evidence:
Exception owner and expiry (if any):
```

**Risk record**

```yaml
id: K8S-001
asset: payments/transaction-api
four_c: Cluster
standard_refs: ["CIS-K8s 5.1.1", "PCI-DSS 7.2.2"]
finding: workload uses a broad cluster-scoped permission
evidence: <restricted-evidence-link>
threat: stolen token can list unrelated resources
severity: high
owner: <team>
target_date: <date>
remediation: replace ClusterRoleBinding with namespaced Role + RoleBinding
validation: expected reads allowed; secrets and other namespaces denied
rollback: revert GitOps revision
status: Open
```

## Useful measures

Services with owners · overdue critical/high findings · workloads meeting the baseline · images
scanned and signed · secrets with rotation evidence · alert acknowledgement time · age of
policy exceptions · successful recovery exercises. Metrics show progress, not compliance.
