# 01 — Target architecture and trust boundaries

> **Goal:** agree on *where* the security boundaries are before hardening anything — especially
> around **digital wallets, transaction execution, signing keys, and partner integrations**.

[← 00-assessment](../00-assessment/README.md) · Next: [02-phase-1-foundation](../02-phase-1-foundation/README.md)

## Target architecture

```mermaid
flowchart TB
  subgraph Cloud["Cloud account (prod) — SSO/MFA, KMS/HSM, audit logs"]
    subgraph Cluster["Kubernetes cluster — private API endpoint"]
      subgraph Edge["edge namespace"]
        GW["Ingress / API gateway"]
        UI["Web GUI (client portal)"]
      end
      subgraph Crit["fintech-core — critical zone, dedicated nodes"]
        Core["transaction & digital wallet engine<br/>(signing · transfers · wallet creation)"]
      end
      subgraph Conn["integrations — connected zone"]
        Int["network-connector<br/>(external financial network APIs)"]
      end
      subgraph Other["reporting — internal"]
        Rep["reporting"]
      end
      Sys["platform: Argo CD, Kyverno, Falco, ESO"]
    end
    KMS["KMS / HSM & Secret manager<br/>(signing keys · credentials · API keys)"]
    Reg["Private registry"]
  end
  Partner["Clients (Web GUI / API)"] -->|TLS| GW
  GW -->|TLS| UI
  UI -->|TLS| Core
  GW -->|TLS| Core
  Core -->|TLS| Int
  Int -->|HTTPS 443| Ext["External financial networks<br/>& settlement providers"]
  Rep -. "denied" .-x Core
  KMS --> Core
  Reg --> Cluster
```

## Steps

| # | Do this | File | Done when |
|---|---|---|---|
| 1 | Decide a dedicated core cluster vs a dedicated tainted node pool | [decision-record-template.md](decision-record-template.md) | Decision recorded |
| 2 | Assign each namespace a zone: `edge`, `fintech-core`, `integrations`, `reporting` | [namespaces.yaml](namespaces.yaml) | Every namespace has labels |
| 3 | Approve allowed flows between zones (becomes NetworkPolicy in phase 1) | [allowed-flows.md](allowed-flows.md) | App owners approve |
| 4 | Choose identity model: SSO for humans, workload identity for pods, OIDC for CI | decision record | Recorded |
| 5 | Preview the namespace labels without applying | `kubectl apply --dry-run=server -f 01-architecture/namespaces.yaml` | No errors |

## Exit gate

- [ ] Zones, flows and signing-key boundaries approved by platform and app owners
- [ ] Environment-specific values (account IDs, endpoint URLs, hostnames) kept in the private
      environments repo, **not** here
