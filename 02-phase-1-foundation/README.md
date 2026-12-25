# 02 — Phase 1: Foundation hardening

> **Goal:** fix the basics — identity, RBAC, pod security, network, secrets, CI — safely, one
> namespace at a time, staging first.

[← 01-architecture](../01-architecture/README.md) · Next: [03-phase-2-advanced](../03-phase-2-advanced/README.md)

```mermaid
flowchart LR
  A["1 RBAC review"] --> B["2 ServiceAccounts"] --> C["3 Pod Security<br/>warn → enforce"]
  C --> D["4 Default-deny<br/>+ allow flows"] --> E["5 Secrets"] --> F["6 CI scanning"] --> G{"Gate"}
```

## Files

| File | Purpose |
|---|---|
| [rbac-review.sh](rbac-review.sh) | Read-only: find cluster-admin, wildcards, unused token mounts |
| [apply-pod-security.sh](apply-pod-security.sh) | Set PSS level on a namespace (dry-run by default) |
| [manifests/default-deny.yaml](manifests/default-deny.yaml) | Default deny + DNS for a namespace |
| [manifests/allow-gateway-to-api.yaml](manifests/allow-gateway-to-api.yaml) | Example allow flow |
| [manifests/app-serviceaccount.yaml](manifests/app-serviceaccount.yaml) | One SA per app, no API token |

Hardened workload template: [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml).

## Steps (run in staging first, then repeat per prod namespace)

| # | Do this | Command | Done when | Rollback |
|---|---|---|---|---|
| 1 | Review RBAC | `./02-phase-1-foundation/rbac-review.sh` | Every cluster-admin/wildcard has an owner + ticket | — (read-only) |
| 2 | Remove/narrow broad bindings via GitOps | PR to GitOps repo | `kubectl auth can-i` tests pass ([06-validation](../06-validation/README.md)) | Git revert |
| 3 | One ServiceAccount per app, token off | edit & apply `manifests/app-serviceaccount.yaml` | Pods use own SA | Git revert |
| 4 | Pod Security **preview** | `./02-phase-1-foundation/apply-pod-security.sh payments restricted` | No warnings listed (or tickets made) | — (dry-run) |
| 5 | Pod Security **enforce** baseline, then restricted | `... payments baseline --apply` then `restricted --apply` | Bad test pod rejected | Re-run with previous level |
| 6 | Harden workloads | copy fields from secure-deployment.yaml | Pods running, PSS restricted passes | Previous Deployment revision |
| 7 | Default-deny network | `kubectl apply -n payments -f 02-phase-1-foundation/manifests/default-deny.yaml` | DNS works, other traffic blocked | `kubectl delete -n payments networkpolicy default-deny` |
| 8 | Add allow flows from `01-architecture/allowed-flows.md` | apply one manifest per flow | Allowed path works | Delete that policy |
| 9 | Secrets: file mounts, encryption at rest, scoped access | [secrets guide](../docs/03-secrets-management.md) | Rotation test passes | Keep old version during overlap |
| 10 | CI scanning on every PR | [secure-ci.yml](../.github/workflows/secure-ci.yml) | PR with a test secret fails | Report-only mode |

## Exit gate

- [ ] Critical/high findings fixed or risk-accepted with owner + expiry
- [ ] All app namespaces enforce at least `baseline`; PCI namespaces `restricted`
- [ ] Every namespace has default-deny
- [ ] [06-validation](../06-validation/README.md) scripts pass in staging and prod
