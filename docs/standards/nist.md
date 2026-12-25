# NIST: CSF 2.0 and SP 800-190

> **In one sentence:** NIST CSF organises your whole security programme into six functions;
> NIST SP 800-190 is the specific guide for container security.

[← Back to standards](README.md)

## NIST CSF 2.0 — six functions

```mermaid
flowchart LR
  G["GOVERN<br/>owners, policy, risk"] --> I["IDENTIFY<br/>inventory, data flows"]
  I --> P["PROTECT<br/>RBAC, PSS, encryption"]
  P --> D["DETECT<br/>audit logs, Falco"]
  D --> R["RESPOND<br/>runbooks, alerts"]
  R --> RC["RECOVER<br/>rollback, restore"]
  RC -.-> G
```

| Function | Kubernetes examples | Roadmap stage |
|---|---|---|
| Govern | Owners, risk register, exception policy | Stage 0 |
| Identify | Cluster/namespace inventory, data-flow diagram | Stage 0–1 |
| Protect | RBAC, Pod Security, NetworkPolicy, secrets, signing | Stage 2–3 |
| Detect | Audit logs, Falco, policy reports | Stage 3 |
| Respond | Alert routing, incident runbooks | Stage 3 |
| Recover | GitOps revert, backups, resilience tests | Stage 4 |

## NIST SP 800-190 — container risks

| Risk area | Countermeasure |
|---|---|
| Image (vulnerabilities, embedded secrets, untrusted) | Scan, no secrets in images, signed images from approved registry |
| Registry (insecure access, stale images) | Private registry, TLS, immutable tags, cleanup |
| Orchestrator (broad admin, mixed sensitivity) | RBAC, separate sensitive workloads by namespace/node pool |
| Container (runtime flaws, unrestricted network) | PSS restricted, NetworkPolicy, runtime detection |
| Host OS (large attack surface) | Minimal container-optimised node images, patching |

## How to assign

Tag tickets and policies with the function, e.g. `compliance.example.com/controls: "NIST-CSF PR.AA"`,
and report progress per function. NIST is a framework, not a scan — evidence comes from the
CIS/PSS/policy results that support each function.
