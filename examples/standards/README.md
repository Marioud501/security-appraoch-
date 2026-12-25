# Standards Examples (Labels + Kyverno)

Two files work together to assign a security standard (like PCI DSS) to specific namespaces:

| File | Purpose |
|---|---|
| [namespace-compliance-labels.yaml](namespace-compliance-labels.yaml) | Marks each namespace with its **owner**, **PCI scope** (`in-scope`, `connected`, `out-of-scope`), and built-in **Pod Security** level (`enforce`, `warn`, `audit`). |
| [kyverno-pci-policies.yaml](kyverno-pci-policies.yaml) | Defines **Kyverno policies** that automatically select namespaces labelled `in-scope` or `connected` (approved registry, CPU/memory limits, `owner` label). |

## How Kyverno works with namespace workloads

```mermaid
flowchart LR
  NS["Namespace labels<br/>pci-dss: in-scope"] --> Match{"Kyverno checks<br/>namespaceSelector"}
  Pod["New Pod deployed<br/>in that namespace"] --> Match
  Match -->|matches| Check{"Rule passes?"}
  Match -->|out-of-scope| Skip["Skipped"]
  Check -->|yes| Allow["Allow Pod"]
  Check -->|no, Audit mode| Warn["Allow + log violation"]
  Check -->|no, Enforce mode| Block["Reject Pod"]
```

1. **Built-in Kubernetes labels (`pod-security.kubernetes.io/*`)** work immediately with no extra tools.
2. **Custom labels (`compliance.example.com/*`)** only take effect when Kyverno matches them with `namespaceSelector`.
3. Every policy starts in `validationFailureAction: Audit` (logs violations without blocking) — switch to `Enforce` only after existing workloads pass.

More details: [docs/standards/README.md](../../docs/standards/README.md) · Apply with [03-phase-2-advanced](../../03-phase-2-advanced/README.md).
