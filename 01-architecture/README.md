# 01 — Target architecture and trust boundaries

> **Goal:** agree on *where* the security boundaries are before hardening anything.

[← 00-assessment](../00-assessment/README.md) · Next: [02-phase-1-foundation](../02-phase-1-foundation/README.md)

## Target architecture

```mermaid
flowchart TB
  subgraph Cloud["Cloud account (prod) — SSO/MFA, KMS, audit logs"]
    subgraph Cluster["Kubernetes cluster — private API endpoint"]
      subgraph Edge["edge namespace"]
        GW["Ingress / gateway"]
      end
      subgraph CDE["payments — PCI in-scope, dedicated nodes"]
        Pay["transaction-api"]
      end
      subgraph Conn["wallet — PCI connected"]
        Wal["wallet-api"]
      end
      subgraph Other["reporting — out of scope"]
        Rep["reporting"]
      end
      Sys["platform: Argo CD, Kyverno, Falco, ESO"]
    end
    SM["Secret manager"]
    Reg["Private registry"]
  end
  GW -->|TLS| Pay
  Wal --> Pay
  Rep -. "denied" .-x Pay
  SM --> Pay
  Reg --> Cluster
```

## Steps

| # | Do this | File | Done when |
|---|---|---|---|
| 1 | Decide one cluster vs dedicated CDE cluster / node pool with the compliance owner | [decision-record-template.md](decision-record-template.md) | Decision recorded |
| 2 | Assign each namespace a zone: edge, PCI in-scope, connected, out-of-scope, platform | [namespaces.yaml](namespaces.yaml) | Every namespace has labels |
| 3 | Draw allowed flows between zones (this becomes NetworkPolicy in phase 1) | [allowed-flows.md](allowed-flows.md) | App owners approve |
| 4 | Choose identity model: SSO for humans, workload identity for pods, OIDC for CI | decision record | Recorded |
| 5 | Preview the namespace labels without applying | `kubectl apply --dry-run=server -f 01-architecture/namespaces.yaml` | No errors |

## Exit gate

- [ ] Zones, flows and identity model approved by platform, app and compliance owners
- [ ] Environment-specific values (account IDs, CIDRs, hostnames) kept in the private
      environments repo, **not** here
