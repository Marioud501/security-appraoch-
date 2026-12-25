# 02 — Phase 1: Foundation hardening

> **Goal:** fix the basics — cloud, identity, RBAC, audit logging, pod security, network, secrets,
> and CI — safely, one namespace at a time, **staging first**.

[← 01-architecture](../01-architecture/README.md) · Next: [03-phase-2-advanced](../03-phase-2-advanced/README.md)

```mermaid
flowchart LR
  C["0 Cloud & nodes"] --> A["1 RBAC review"] --> B["2 ServiceAccounts"]
  B --> AU["3 Audit policy"] --> P["4 Pod Security<br/>warn → enforce"]
  P --> D["5 Default-deny<br/>+ allow flows"] --> E["6 Secrets & CI"] --> G{"Gate"}
```

## Files

| File | Purpose |
|---|---|
| [cloud-and-nodes.md](cloud-and-nodes.md) | **Do → Verify → Rollback** runbook for Cloud IAM, API endpoint, KMS, Pod Identity, security groups, IMDSv2 |
| [ci-and-app-checklist.md](ci-and-app-checklist.md) | **Do → Verify → Rollback** runbook for branch protection, ConfigMap vs `.env`, and OWASP API checks |
| [rbac-review.sh](rbac-review.sh) | Read-only: find `cluster-admin`, wildcards, secret readers, and unused token mounts |
| [apply-pod-security.sh](apply-pod-security.sh) | Set Pod Security level on a namespace (dry-run by default) |
| [manifests/audit-policy.yaml](manifests/audit-policy.yaml) | Minimal Kubernetes API audit policy |
| [manifests/default-deny.yaml](manifests/default-deny.yaml) | Default-deny + DNS allow for a namespace |
| [manifests/allow-gateway-to-api.yaml](manifests/allow-gateway-to-api.yaml) | Example allow flow |
| [manifests/app-serviceaccount.yaml](manifests/app-serviceaccount.yaml) | One ServiceAccount per app, token automount off |

Hardened workload template: [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml).

## Steps (run in staging first, then repeat per prod namespace)

| # | Do this | Command / file | Done when | Rollback |
|---|---|---|---|---|
| 0 | Cloud & worker nodes (`1.1–1.6`) | Follow [cloud-and-nodes.md](cloud-and-nodes.md) | Verify checks pass | Per-step rollback in file |
| 1 | Review RBAC | `./02-phase-1-foundation/rbac-review.sh` | Every finding has an owner + ticket | — (read-only) |
| 2 | Remove/narrow broad bindings via GitOps | PR to GitOps repo | `kubectl auth can-i` tests pass ([06-validation](../06-validation/README.md)) | Git revert |
| 3 | One ServiceAccount per app, token off | Edit & apply [manifests/app-serviceaccount.yaml](manifests/app-serviceaccount.yaml) | Pods use own SA | Git revert |
| 4 | Enable API audit policy | [manifests/audit-policy.yaml](manifests/audit-policy.yaml) (or managed EKS/AKS/GKE logging) | Logs reach central store | Revert flag / logging |
| 5 | Pod Security **preview** | `./02-phase-1-foundation/apply-pod-security.sh <namespace> restricted` | No warnings listed (or tickets made) | — (dry-run) |
| 6 | Pod Security **enforce** `baseline`, then `restricted` | `./02-phase-1-foundation/apply-pod-security.sh <namespace> restricted --apply` | Bad test pod rejected | Re-run with previous level |
| 7 | Harden workloads | Copy fields from [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) | Pods running, PSS `restricted` passes | Previous Deployment revision |
| 8 | Default-deny network | `kubectl apply -n <namespace> -f 02-phase-1-foundation/manifests/default-deny.yaml` | DNS works, other traffic blocked | `kubectl delete -n <namespace> networkpolicy default-deny` |
| 9 | Add allow flows from [allowed-flows.md](../01-architecture/allowed-flows.md) | Apply one manifest per flow | Allowed path works | Delete that policy |
| 10 | Secrets: file mounts, encryption at rest, scoped access | [03-secrets-management.md](../docs/03-secrets-management.md) | Rotation test passes | Keep old version during overlap |
| 11 | Branch protection, CI & app checks | [ci-and-app-checklist.md](ci-and-app-checklist.md) · [secure-ci.yml](../.github/workflows/secure-ci.yml) | PR with test secret fails | Report-only mode |

## Verify everything in one command
```bash
./06-validation/validate-all.sh <namespace> <app-name> <port>
```
Expected: `ALL PASS` and a saved report in `evidence/<date>/validation/`.

## Official docs
[Kubernetes Pod Security Admission](https://kubernetes.io/docs/concepts/security/pod-security-admission/) ·
[Kubernetes RBAC](https://kubernetes.io/docs/reference/access-authn-authz/rbac/) ·
[Kubernetes Network Policies](https://kubernetes.io/docs/concepts/services-networking/network-policies/) ·
[Kubernetes Auditing](https://kubernetes.io/docs/tasks/debug/debug-cluster/audit/)

## Exit gate

- [ ] Critical/high findings fixed or risk-accepted with owner + expiry
- [ ] All app namespaces enforce at least `baseline`; critical namespaces `restricted`
- [ ] Every namespace has default-deny + explicit allows
- [ ] [06-validation](../06-validation/README.md) scripts pass in staging and prod
