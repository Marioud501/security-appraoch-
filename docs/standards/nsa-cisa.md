# NSA/CISA Kubernetes Hardening Guide

> **In one sentence:** free government guidance that lists the most important Kubernetes
> hardening steps — a good "first baseline" before the detailed CIS checklist.

[← Back to standards](README.md)

```mermaid
flowchart LR
  A["Pod security"] --> B["Network separation"] --> C["Authentication +<br/>authorisation"]
  C --> D["Audit logging +<br/>threat detection"] --> E["Upgrades +<br/>app security"]
```

| Area | Key recommendations | Concept / example | Execute in |
|---|---|---|---|
| Pod security | Non-root, immutable filesystem, scan images, PSS | [PSS](pod-security-standards.md), [Deployment](../../examples/kubernetes/secure-deployment.yaml) | [02-phase-1-foundation](../../02-phase-1-foundation/README.md) |
| Network separation | NetworkPolicy, restrict control-plane access, encrypt Secrets | [network-policy.yaml](../../examples/kubernetes/network-policy.yaml), [encryption.md](../../examples/kubernetes/encryption.md) | [02-phase-1-foundation](../../02-phase-1-foundation/README.md) |
| AuthN / AuthZ | Disable anonymous auth, strong auth, RBAC least privilege | [RBAC](../../examples/kubernetes/rbac-config-reader.yaml) | [02-phase-1-foundation](../../02-phase-1-foundation/README.md) |
| Logging & detection | Audit logs, central logging, alerting | [Roadmap stage 3](../02-roadmap.md) | [03-phase-2-advanced](../../03-phase-2-advanced/README.md) |
| Upgrades | Patch promptly, scan for vulnerabilities | [CI/CD](../05-ci-cd-gitops.md) | [07-operations](../../07-operations/README.md) |

## When to use NSA/CISA vs CIS

- **Start with NSA/CISA** when you want the highest-impact Kubernetes fixes quickly in plain language.
- **Move to [CIS](cis-benchmarks.md)** when you need a numbered, auditable configuration checklist for your cluster, cloud provider, or Docker hosts.

## How to assign and check

```bash
kubectl label namespace payments compliance.example.com/nsa=baseline
kubescape scan framework nsa                                    # whole cluster
kubescape scan framework nsa --include-namespaces payments      # one namespace
```

Fix failures in the order: exposed/critical → privileges → network → logging. NSA/CISA overlaps
heavily with CIS; treat CIS as the detailed version and use NSA for quick wins.
