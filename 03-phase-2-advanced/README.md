# 03 — Phase 2: Advanced controls

> **Goal:** automatic guardrails — admission policies, signed images, optional sandboxing,
> runtime detection, and DAST. Start **only** after the [phase 1 gate](../02-phase-1-foundation/README.md) passes.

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
| [policies/baseline-policies.yaml](policies/baseline-policies.yaml) | Cluster-wide pod rules (starts in `Audit`) |
| [policies/verify-image-signature.yaml](policies/verify-image-signature.yaml) | Only images signed by your CI (starts in `Audit`) |
| [enforce-policy.sh](enforce-policy.sh) | Switch one policy `Audit` ↔ `Enforce` |
| [runtime-class-sandbox.yaml](runtime-class-sandbox.yaml) | Optional gVisor `RuntimeClass` for untrusted workloads |
| [install-falco.sh](install-falco.sh) + [falco-values.yaml](falco-values.yaml) | Runtime threat detection |

Optional compliance-scoped policies: [kyverno-pci-policies.yaml](../examples/standards/kyverno-pci-policies.yaml).

## Steps (Do → Verify → Rollback)

| # | Do this | Command | Verify (Done when) | Rollback |
|---|---|---|---|---|
| 1 | Install Kyverno in staging (set tested chart version) | `KYVERNO_CHART_VERSION=<ver> ./03-phase-2-advanced/install-kyverno.sh` | `kubectl get pods -n kyverno` shows 3 admission pods Ready | `helm uninstall kyverno -n kyverno` |
| 2 | Apply policies in `Audit` mode | `kubectl apply -f 03-phase-2-advanced/policies/` | `kubectl get clusterpolicy` shows `READY: true` | `kubectl delete -f 03-phase-2-advanced/policies/` |
| 3 | Read violations | `kubectl get policyreport -A` | One ticket per failing workload | — (read-only) |
| 4 | Fix failing workloads | Use [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml) | `0` failures for the policy | Git revert |
| 5 | Switch **one** policy to `Enforce` | `./03-phase-2-advanced/enforce-policy.sh <policy> Enforce` | [validate-pod-security.sh](../06-validation/validate-pod-security.sh) rejects bad pod | `./03-phase-2-advanced/enforce-policy.sh <policy> Audit` |
| 6 | Image signature verification | Replace `<org>/<repo>` & registry in `policies/verify-image-signature.yaml`, apply, then enforce | Unsigned test image is rejected | Switch policy back to `Audit` |
| 7 | *Optional:* sandboxing | `kubectl apply -f 03-phase-2-advanced/runtime-class-sandbox.yaml` (requires gVisor/Kata on nodes) | `kubectl get runtimeclass gvisor` exists | `kubectl delete runtimeclass gvisor` |
| 8 | Install Falco on a small pool first | `FALCO_CHART_VERSION=<ver> ./03-phase-2-advanced/install-falco.sh` | Test `cat /etc/shadow` in a staging pod triggers an alert | `helm uninstall falco -n falco` |
| 9 | OWASP ZAP scan against **staging only** | `docker run --rm -t ghcr.io/zaproxy/zaproxy:stable zap-baseline.py -t https://<staging-host>` | Findings triaged in backlog | — |
| 10 | Tag policies with standard IDs | [docs/standards/README.md](../docs/standards/README.md) | Policies carry `compliance.example.com/controls` | — |

## Official docs
[Kyverno](https://kyverno.io/docs/installation/methods/) ·
[Sigstore Cosign](https://docs.sigstore.dev/cosign/verifying/verify/) ·
[Falco](https://falco.org/docs/getting-started/falco-kubernetes-quickstart/) ·
[gVisor](https://gvisor.dev/docs/user_guide/quick_start/kubernetes/) ·
[OWASP ZAP](https://www.zaproxy.org/docs/docker/baseline-scan/)

## Exit gate

- [ ] Kyverno HA; failure behaviour (fail-open vs fail-closed) documented and tested
- [ ] Core policies enforced; exceptions have owner + expiry in [exception-register.csv](../07-operations/exception-register.csv)
- [ ] Unsigned images rejected in production
- [ ] Falco alerts reach a named owner on every node
