# 06 — Validation

> **Goal:** prove every control works — the allowed thing works **and** the forbidden thing is
> blocked. Run after every change, in staging and then production.

[← 05-implementation-roadmap](../05-implementation-roadmap/README.md) · Next: [07-operations](../07-operations/README.md)

```mermaid
flowchart LR
  A["Write expected result"] --> B["Run validate-all.sh"] --> C{"All PASS?"}
  C -->|yes| D["Save report as evidence"]
  C -->|no| E["Fix or roll back"] --> B
```

## Files

| File | Checks |
|---|---|
| [validate-all.sh](validate-all.sh) | Runs every check below and saves a report |
| [validate-rbac.sh](validate-rbac.sh) | ServiceAccount can / cannot do expected actions |
| [validate-pod-security.sh](validate-pod-security.sh) | Bad pod rejected, good pod accepted (server dry-run) |
| [validate-network.sh](validate-network.sh) | Allowed path works, blocked path fails |
| [test-pods/bad-pod.yaml](test-pods/bad-pod.yaml) | Privileged/root pod — must be rejected |
| [test-pods/good-pod.yaml](test-pods/good-pod.yaml) | Hardened pod — must be accepted |

## Steps

| # | Do this | Command | Expected |
|---|---|---|---|
| 1 | RBAC | `./06-validation/validate-rbac.sh payments transaction-api` | PASS lines only |
| 2 | Pod Security / Kyverno | `./06-validation/validate-pod-security.sh payments` | bad pod REJECTED, good pod ACCEPTED |
| 3 | Network | `./06-validation/validate-network.sh payments transaction-api 8080` | DNS ok, unrelated namespace blocked |
| 4 | Signed images | `cosign verify ...` ([CI/CD guide](../docs/05-ci-cd-gitops.md)) | Verified |
| 5 | Everything + report | `./06-validation/validate-all.sh payments transaction-api 8080` | Report in `evidence/<date>/validation/` |

Scripts use server-side dry-run where possible and delete any temporary test pod they create.
