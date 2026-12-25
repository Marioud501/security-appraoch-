# Allowed flows (template)

Everything not listed is denied. Each row becomes one NetworkPolicy (or firewall rule) in phase 1.

| # | From (namespace / app) | To (destination) | Port | Reason | Approved by |
|---|---|---|---|---|---|
| 1 | edge / ingress-gateway | edge / web-gui | TCP 80/443 | Client portal traffic | |
| 2 | edge / web-gui | fintech-core / backend-svc | TCP 8080 | Client GUI calls (wallets & transactions) | |
| 3 | all | kube-system / kube-dns | UDP+TCP 53 | DNS | |
| 4 | fintech-core / backend-svc | Cloud 2 / integration server (URL from `.env` / ConfigMap) | TCP 443 | Cross-cloud transaction & network integration | |
| 5 | Cloud 2 / integration server | external financial networks | TCP 443 | Partner network calls (firewall allowlist) | |
