# Card and wallet data flow (template)

> Use **descriptions only**. Never paste real card numbers, customer data, or secret values.

```mermaid
flowchart LR
  Partner["Client (Web GUI / API)"] -->|TLS| Edge["Ingress / API gateway"]
  Edge --> UI["Web GUI (portal)"]
  UI -->|TLS| Core["fintech-core (wallets & transactions)"]
  Edge -->|TLS| Core
  Core --> Int["integrations (network connector)"]
  Int --> Ext["External financial networks"]
  Core --> DB[("Database")]
  Core --> Logs["Logs / traces"]
```

Edit the diagram to match reality.

| Question | Answer | Evidence link |
|---|---|---|
| Where does card data enter? | | |
| Is it stored? Where (DB, logs, backups, caches)? | | |
| Is it tokenised? By whom? | | |
| Which namespaces / services touch it? | | |
| Which systems can connect to those services (CI, Argo CD, logging, admins)? | | |
| Does card data reach non-production? | | |
| Which third parties receive it? | | |

## Scope decision (filled by compliance owner / QSA)

| Namespace / system | in-scope / connected / out-of-scope | Decided by | Date |
|---|---|---|---|
| | | | |
