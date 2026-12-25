# Card and wallet data flow (template)

> Use **descriptions only**. Never paste real card numbers, customer data, or secret values.

```mermaid
flowchart LR
  User["Customer"] -->|TLS| Edge["Ingress / gateway"]
  Edge --> Pay["payments (CDE?)"]
  Pay --> PSP["Payment provider / tokeniser"]
  Pay --> DB[("Database")]
  Pay --> Logs["Logs / traces"]
  Wallet["wallet"] --> Pay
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
