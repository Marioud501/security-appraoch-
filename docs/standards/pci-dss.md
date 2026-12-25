# PCI DSS v4.0.1 on Kubernetes

> **In one sentence:** if your systems store, process or transmit payment card data, PCI DSS
> applies to them **and** to everything that can connect to them — so isolate card workloads in
> their own namespaces/nodes and prove the 12 requirements there.

[← Back to standards](README.md)

> [!IMPORTANT]
> Only your compliance owner / QSA (Qualified Security Assessor) decides PCI scope. This page
> helps engineers prepare technical evidence; it is not an attestation.

## Scope: the most important step

```mermaid
flowchart LR
  subgraph CDE["Cardholder Data Environment (in scope)"]
    Pay["payments namespace"]
  end
  subgraph Conn["Connected (in scope)"]
    Wallet["wallet namespace"]
    Ctrl["CI, Argo CD, logging,<br/>DNS, secret store"]
  end
  subgraph Out["Out of scope (if segmented)"]
    Rep["reporting"]
    Dev["dev namespaces"]
  end
  Wallet --> Pay
  Ctrl --> Pay
  Rep -. "blocked by NetworkPolicy + firewall" .-x Pay
```

Ways to **reduce** scope: tokenisation or a hosted payment page (you never see card numbers),
a dedicated cluster or dedicated node pool for card workloads, strict NetworkPolicy plus cloud
firewalls, and separate cloud accounts. A shared cluster puts its control plane, nodes and
admins in scope.

## The 12 requirements mapped to Kubernetes

| # | Requirement | Kubernetes / cloud controls | Evidence |
|---|---|---|---|
| 1 | Network security controls | Default-deny NetworkPolicy, security groups, private API endpoint, egress control | Policies + allow/deny test results |
| 2 | Secure configurations | CIS Benchmark, Pod Security `restricted`, no default passwords | kube-bench / kubescape reports |
| 3 | Protect stored account data | KMS encryption at rest for Secrets, volumes, backups; no card data in logs | Encryption config, log review |
| 4 | Encrypt in transit | TLS at ingress, mTLS between services where needed | TLS scan, cert inventory |
| 5 | Anti-malware | Runtime detection (Falco), image scanning, read-only filesystems | Falco alerts, scan reports |
| 6 | Secure software | SAST, dependency/image scanning, code review, approved registries | CI logs, PR approvals |
| 7 | Restrict access by need-to-know | Least-privilege RBAC, one ServiceAccount per app, namespaced roles | RBAC review, `kubectl auth can-i` tests |
| 8 | Identify and authenticate | SSO + MFA for cluster access, no shared accounts, short-lived tokens | IdP config, access list |
| 9 | Physical access | Cloud provider responsibility (get their AOC) | Provider AOC |
| 10 | Log and monitor | API audit logs, cloud audit, central log store, 12-month retention (3 months readily available) | Log config, retention proof |
| 11 | Test security regularly | Vulnerability scans, penetration tests, segmentation tests (every 6 months for service providers) | Scan/pentest reports |
| 12 | Policies and programme | Risk register, incident response, ownership | Documents in this repo's process |

## How to assign PCI DSS in Kubernetes

```mermaid
flowchart LR
  A["Label namespaces<br/>pci-dss=in-scope"] --> B["Pod Security<br/>restricted"] --> C["Kyverno PCI policies<br/>select by label"]
  C --> D["Default-deny network<br/>+ dedicated nodes"] --> E["Scan + collect<br/>evidence"]
```

1. **Label** card and connected namespaces:

   ```bash
   kubectl label namespace payments compliance.example.com/pci-dss=in-scope
   kubectl label namespace wallet   compliance.example.com/pci-dss=connected
   ```

2. **Enforce Pod Security** `restricted` on those namespaces.
3. **Apply policies** that select the label: approved registry, no privileged pods, required
   resource limits, required NetworkPolicy — see
   [kyverno-pci-policies.yaml](../../examples/standards/kyverno-pci-policies.yaml).
4. **Isolate**: dedicated node pool with taints, e.g. `pci=true:NoSchedule`, and tolerations only on PCI workloads.
5. **Segment**: default deny, allow only documented flows; test segmentation regularly.
6. **Log**: API server audit logs + application logs to a protected store with retention.
7. **Evidence**: scheduled scans scoped to PCI namespaces:

   ```bash
   kubescape scan framework nsa --include-namespaces payments,wallet --format json --output pci-scan.json
   kubectl get policyreport -n payments
   ```

## Common mistakes

- Assuming a separate namespace alone is segmentation — shared nodes and admins can stay in scope.
- Card numbers in logs, traces or error messages.
- CI or Argo CD with cluster-admin over the CDE but not treated as in scope.
- No evidence history — one scan the day before the audit is not enough.
