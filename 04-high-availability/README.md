# 04 — High availability

> **Goal:** security controls must not take the service down. Make workloads and security
> tools survive node/zone loss, and prove it.

[← 03-phase-2-advanced](../03-phase-2-advanced/README.md) · Next: [05-implementation-roadmap](../05-implementation-roadmap/README.md)

```mermaid
flowchart LR
  A["1 Check replicas +<br/>zones"] --> B["2 Add PDB"] --> C["3 Spread across zones"]
  C --> D["4 HA for Kyverno,<br/>ESO, Argo CD"] --> E["5 Failure drills"] --> F{"Gate"}
```

## Files

| File | Purpose |
|---|---|
| [ha-check.sh](ha-check.sh) | Read-only: single-replica deployments, missing PDBs, zone spread |
| [manifests/pdb.yaml](manifests/pdb.yaml) | PodDisruptionBudget example |
| [manifests/topology-spread-patch.yaml](manifests/topology-spread-patch.yaml) | Patch to spread pods across zones |
| [failure-drills.md](failure-drills.md) | Drills to run in staging, with expected results |

## Steps

| # | Do this | Command | Done when |
|---|---|---|---|
| 1 | Find weak spots | `./04-high-availability/ha-check.sh payments` | List reviewed |
| 2 | Critical apps: ≥ 3 replicas | edit Deployment in GitOps | `kubectl get deploy -n payments` |
| 3 | Add PDB | `kubectl apply -f 04-high-availability/manifests/pdb.yaml` | `kubectl get pdb -n payments` shows ALLOWED ≥ 1 |
| 4 | Spread across zones | `kubectl patch deploy transaction-api -n payments --patch-file 04-high-availability/manifests/topology-spread-patch.yaml` | Pods in ≥ 2 zones |
| 5 | Security tools HA: Kyverno 3 replicas, Argo CD / ESO 2+ | Helm values | `ha-check.sh kyverno` clean |
| 6 | Run drills | [failure-drills.md](failure-drills.md) | All expected results met |

## Exit gate

- [ ] Critical services survive one node and one zone loss within SLO
- [ ] Admission webhook outage behaviour tested and documented
- [ ] Drill results stored as evidence
