# Allowed flows (template)

Everything not listed is denied. Each row becomes one NetworkPolicy in phase 1.

| # | From (namespace / app) | To (namespace / app) | Port | Reason | Approved by |
|---|---|---|---|---|---|
| 1 | edge / web-gui & api-gateway | fintech-core / transaction-engine | TCP 8080 | Client GUI & API (digital wallets & transactions) | |
| 2 | fintech-core / transaction-engine | integrations / network-connector | TCP 8080 | Submit signed transactions & sync balances | |
| 3 | all | kube-system / kube-dns | UDP+TCP 53 | DNS | |
| 4 | integrations / network-connector | external financial network endpoints | TCP 443 | Partner network calls (via egress allowlist/proxy) | |
