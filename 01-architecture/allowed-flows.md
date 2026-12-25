# Allowed flows (template)

Everything not listed is denied. Each row becomes one NetworkPolicy in phase 1.

| # | From (namespace / app) | To (namespace / app) | Port | Reason | Approved by |
|---|---|---|---|---|---|
| 1 | edge / gateway | payments / transaction-api | TCP 8080 | Customer API | |
| 2 | wallet / wallet-api | payments / transaction-api | TCP 8080 | Wallet top-up | |
| 3 | all | kube-system / kube-dns | UDP+TCP 53 | DNS | |
| 4 | payments / transaction-api | external payment provider | TCP 443 | Card authorisation (egress gateway) | |
