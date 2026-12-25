# 03 — Phase 2: Advanced controls

> **Goal:** automatic guardrails — admission policies, signed images, runtime detection, DAST.
> Start **only** after the phase 1 gate passes.

[← 02-phase-1-foundation](../02-phase-1-foundation/README.md) · Next: [04-high-availability](../04-high-availability/README.md)

```mermaid
flowchart LR
  A["1 Install Kyverno<br/>(HA)"] --> B["2 Policies in Audit"] --> C["3 Fix violations"]
  C --> D["4 Enforce one by one"] --> E["5 Verify image signatures"]
  E --> F["6 Falco runtime detection"] --> G["7 DAST in non-prod"] --> H{"Gate"}
```

## Files

| File | Purpose |
|---|---|
| [install-kyverno.sh](install-kyverno.sh) | Install Kyverno with Helm, 3 replicas |
| [policies/baseline-policies.yaml](policies/baseline-policies.yaml) | Cluster-wide pod rules (Audit) |
| [policies/verify-image-signature.yaml](policies/verify-image-signature.yaml) | Only images signed by your CI (Audit) |
| [install-falco.sh](install-falco.sh) + [falco-values.yaml](falco-values.yaml) | Runtime detection |
| [enforce-policy.sh](enforce-policy.sh) | Switch one policy Audit → Enforce |

PCI-only policies: [kyverno-pci-policies.yaml](../examples/standards/kyverno-pci-policies.yaml).

## Steps

| # | Do this | Command | Done when | Rollback |
|---|---|---|---|---|
| 1 | Install Kyverno in staging | `./03-phase-2-advanced/install-kyverno.sh` | 3 admission pods Ready | `helm uninstall kyverno -n kyverno` |
| 2 | Apply policies in Audit | `kubectl apply -f 03-phase-2-advanced/policies/` and the PCI file | `kubectl get clusterpolicy` shows READY | `kubectl delete -f ...` |
| 3 | Read violations | `kubectl get policyreport -A` | Ticket per failing workload | — |
| 4 | Fix workloads | follow tickets | 0 failures for a policy | Git revert |
| 5 | Enforce one policy | `./03-phase-2-advanced/enforce-policy.sh <policy>` | Bad test pod rejected ([06-validation](../06-validation/README.md)) | `... <policy> Audit` |
| 6 | Signature verification | set identity in `verify-image-signature.yaml`, apply, then enforce | Unsigned image rejected | Back to Audit |
| 7 | Falco on a small node pool first | `./03-phase-2-advanced/install-falco.sh` | Test alert arrives at owner channel | `helm uninstall falco -n falco` |
| 8 | OWASP ZAP against **non-prod** with test accounts | `docker run --rm -t ghcr.io/zaproxy/zaproxy:stable zap-baseline.py -t https://<staging-host>` | Findings triaged | — |
| 9 | Map controls to standards | [standards](../docs/standards/README.md) | Each policy has `compliance.example.com/controls` annotation | — |

## Exit gate

- [ ] Kyverno HA; failure behaviour (fail-open vs fail-closed) documented and tested
- [ ] Core policies enforced; exceptions have owner + expiry
- [ ] Unsigned images rejected in production
- [ ] Falco alerts reach a named owner on every node
