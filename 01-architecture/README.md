# 01 — Target architecture and trust boundaries

> **Goal:** agree on *where* the security boundaries are before hardening anything — especially
> around **the Web GUI, `backend-svc`, signing keys, and the cross-cloud integration server**.

[← 00-assessment](../00-assessment/README.md) · Next: [02-phase-1-foundation](../02-phase-1-foundation/README.md)

## Target architecture

```mermaid
flowchart TB
  Partner["Clients (Web GUI)"]
  subgraph Cloud1["Cloud 1 (main prod) — SSO/MFA, KMS/HSM, audit logs"]
    subgraph Cluster["Kubernetes cluster — private API endpoint"]
      subgraph Edge["edge namespace"]
        GW["Ingress / API gateway"]
        UI["Web GUI (client portal)"]
      end
      subgraph Crit["fintech-core — critical zone, dedicated nodes"]
        BE["backend-svc<br/>(wallets · transactions)<br/>.env / ConfigMap URL var"]
      end
      subgraph Other["reporting — internal"]
        Rep["reporting"]
      end
      Sys["platform: Argo CD, Kyverno, Falco, ESO"]
    end
    KMS["KMS / HSM & Secret manager<br/>(signing keys · integration API keys)"]
    Reg["Private registry"]
  end
  subgraph Cloud2["Cloud 2 (separate cloud)"]
    Int["Integration server<br/>(external financial networks)"]
    Ext["External financial networks<br/>& settlement providers"]
  end
  Partner -->|TLS| GW
  GW -->|TLS| UI
  UI -->|TLS| BE
  BE -->|"HTTPS 443 (URL from .env / ConfigMap)"| Int
  Int -->|HTTPS 443| Ext
  Rep -. "denied" .-x BE
  KMS --> BE
  Reg --> Cluster
```

> [!TIP]
> Keeping the remote integration **URL** in a ConfigMap / `.env` var is fine for non-secret
> config — move any **API keys, tokens, or signing keys** out of `.env` files into your secret
> manager (ESO / mounted files). See [secrets guide](../docs/03-secrets-management.md).

## Steps

| # | Do this | File | Done when |
|---|---|---|---|
| 1 | Decide a dedicated core cluster vs a dedicated tainted node pool | [decision-record-template.md](decision-record-template.md) | Decision recorded |
| 2 | Assign each namespace a zone: `edge`, `fintech-core`, `reporting` | [namespaces.yaml](namespaces.yaml) | Every namespace has labels |
| 3 | Approve allowed flows (including cross-cloud egress to Cloud 2) | [allowed-flows.md](allowed-flows.md) | App owners approve |
| 4 | Choose identity model: SSO for humans, workload identity for pods, OIDC for CI | decision record | Recorded |
| 5 | Preview the namespace labels without applying | `kubectl apply --dry-run=server -f 01-architecture/namespaces.yaml` | No errors |

## Exit gate

- [ ] Zones, cross-cloud link (Cloud 1 → Cloud 2), and signing-key boundaries approved
- [ ] Environment-specific values (`.env` URLs, account IDs, hostnames) kept in the private
      environments repo or secret manager, **not** here
