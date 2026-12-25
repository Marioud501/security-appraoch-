# 05 — Implementation roadmap (timeline and backlog)

> **Goal:** turn phases into a time-boxed plan with owners. Adjust durations to team size.

[← 04-high-availability](../04-high-availability/README.md) · Next: [06-validation](../06-validation/README.md)

## Timeline (example for a small platform team)

```mermaid
flowchart LR
  W1["Weeks 1–2<br/>00 Assessment"] --> W3["Week 3<br/>01 Architecture"]
  W3 --> W4["Weeks 4–9<br/>02 Phase 1 Foundation"]
  W4 --> W10["Weeks 10–15<br/>03 Phase 2 Advanced"]
  W10 --> W16["Weeks 16–17<br/>04 High availability"]
  W16 --> Ops["Week 18+<br/>07 Operations (ongoing)"]
  V["06 Validation — after every change"] -.-> W4 & W10 & W16
```

| Phase | Weeks | Main deliverable | Gate owner |
|---|---|---|---|
| [00-assessment](../00-assessment/README.md) | 1–2 | Inventory, data flow, risk register | Team lead + compliance |
| [01-architecture](../01-architecture/README.md) | 3 | Zones, flows, identity decisions | Platform + compliance |
| [02-phase-1-foundation](../02-phase-1-foundation/README.md) | 4–9 | RBAC, PSS, network, secrets, CI | Platform lead |
| [03-phase-2-advanced](../03-phase-2-advanced/README.md) | 10–15 | Kyverno, signing, Falco, DAST | Security lead |
| [04-high-availability](../04-high-availability/README.md) | 16–17 | PDBs, spread, drills | SRE lead |
| [07-operations](../07-operations/README.md) | 18+ | Scheduled scans, rotation, reviews | Platform + security |

## Files

| File | Purpose |
|---|---|
| [backlog.csv](backlog.csv) | Ready-to-import ticket list (Jira/Linear/GitHub) |
| [ticket-template.md](ticket-template.md) | Fields every ticket must have |

## How to use

1. Import `backlog.csv` into your tracker.
2. Assign an owner and sprint to each row; add rows from `00-assessment/risk-register.csv`.
3. Each sprint: pick tickets → do them in staging → run [06-validation](../06-validation/README.md) → promote → attach evidence link.
4. A phase is closed only when its README exit gate is fully ticked.
