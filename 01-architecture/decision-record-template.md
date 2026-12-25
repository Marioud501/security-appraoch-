# Architecture decision record (template)

**Title:**  
**Date:**  
**Status:** Proposed / Accepted / Replaced  
**Deciders:**

## Context
What problem or security requirement (e.g. isolating digital wallet signing keys and transaction
execution from other workloads) forces a decision?

## Options
| Option | Pros | Cons | Cost |
|---|---|---|---|
| A. Dedicated core cluster | Smallest blast radius around signing keys, wallets, and transactions | More clusters to run and upgrade | |
| B. Shared cluster, dedicated tainted node pool | Lower cost, simpler ops | Control plane and cluster admins can still impact critical workloads | |

## Decision
Chosen option and why.

## Consequences
What changes, who owns it, how it will be validated.
