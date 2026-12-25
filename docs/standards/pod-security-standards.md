# Pod Security Standards (PSS)

> **In one sentence:** Kubernetes has three built-in safety levels for pods — `privileged`,
> `baseline`, `restricted` — and you assign one to each namespace with a label.

[← Back to standards](README.md)

```mermaid
flowchart LR
  P["privileged<br/>no restrictions<br/>(system tools only)"] --> B["baseline<br/>blocks known escalations<br/>(minimum for all apps)"]
  B --> R["restricted<br/>full hardening<br/>(target for prod / PCI)"]
```

| Level | Blocks | Use for |
|---|---|---|
| `privileged` | Nothing | CNI, storage, monitoring agents in system namespaces |
| `baseline` | Privileged pods, host network/PID/IPC, hostPath, extra capabilities | All application namespaces (minimum) |
| `restricted` | Baseline **plus** must run non-root, drop ALL capabilities, no privilege escalation, seccomp `RuntimeDefault` | Production, payments, anything in compliance scope |

## How to assign

Add labels to the namespace. Three modes:

| Mode | What happens |
|---|---|
| `enforce` | Violating pods are **rejected** |
| `warn` | User sees a warning, pod still created |
| `audit` | Violation recorded in the audit log |

```yaml
metadata:
  labels:
    pod-security.kubernetes.io/enforce: baseline
    pod-security.kubernetes.io/enforce-version: v1.30   # pin to your cluster minor version
    pod-security.kubernetes.io/warn: restricted
    pod-security.kubernetes.io/audit: restricted
```

Or with kubectl:

```bash
kubectl label namespace payments pod-security.kubernetes.io/warn=restricted
# preview what would break, without changing anything:
kubectl label --dry-run=server --overwrite namespace payments pod-security.kubernetes.io/enforce=restricted
```

## Safe rollout

```mermaid
flowchart LR
  A["warn + audit = restricted"] --> B["Read warnings,<br/>fix workloads"] --> C["enforce = baseline"] --> D["enforce = restricted"]
```

The [hardened Deployment](../../examples/kubernetes/secure-deployment.yaml) passes `restricted`.

## Maps to

CIS Kubernetes section 5.2 (Pod Security) · NSA/CISA "Pod security" · PCI DSS 2.2 (secure
configuration) · NIST SP 800-190 runtime controls.
