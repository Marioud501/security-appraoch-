# 00 — Assessment (look, don't touch)

> **Goal:** know exactly what you have, who owns it, and where card data flows — **without
> changing anything**.

[← Roadmap index](../docs/02-roadmap.md) · Next: [01-architecture](../01-architecture/README.md)

```mermaid
flowchart LR
  A["1 Name owners"] --> B["2 Run inventory.sh"] --> C["3 Fill data-flow template"]
  C --> D["4 Run baseline scans"] --> E["5 Write risk register"] --> G{"Gate: owners sign off"}
```

## Files

| File | Purpose |
|---|---|
| [inventory.sh](inventory.sh) | Read-only cluster inventory → `evidence/` (git-ignored) |
| [baseline-scan.sh](baseline-scan.sh) | Read-only CIS / NSA scan with kubescape |
| [owners-template.md](owners-template.md) | Who owns, approves, and restores what |
| [data-flow-template.md](data-flow-template.md) | Trace card / wallet data and PCI scope questions |
| [risk-register.csv](risk-register.csv) | Findings with owner, severity, due date |

## Steps

| # | Do this | Command / file | Done when |
|---|---|---|---|
| 1 | Fill in owners (business, platform, app, compliance, incident) | `owners-template.md` | Every row has a name |
| 2 | Point `kubectl` at the cluster with a **read-only** account | `kubectl config current-context` | Correct cluster shown |
| 3 | Collect inventory | `./00-assessment/inventory.sh` | `evidence/<date>/inventory/` has files |
| 4 | List cloud accounts, VPCs, API endpoint access, registries, secret stores (cloud console / IaC) | add to `evidence/` | Owner confirms list |
| 5 | Trace card and wallet data | `data-flow-template.md` | Compliance owner reviewed |
| 6 | Run baseline scans | `./00-assessment/baseline-scan.sh` | Reports in `evidence/<date>/scans/` |
| 7 | Copy each Fail into the risk register | `risk-register.csv` | Each row has owner + date |

## Exit gate

- [ ] Owners confirmed
- [ ] Inventory and scans stored in the access-controlled evidence location
- [ ] PCI scope question assigned to the compliance owner / QSA
- [ ] Every "unknown" has an owner and target date

> [!CAUTION]
> `evidence/` is git-ignored. Move it to an access-controlled store. Never commit secret values,
> card numbers, kubeconfigs, or raw audit logs to this repository.
