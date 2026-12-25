# Architecture decision record (template)

**Title:**  
**Date:**  
**Status:** Proposed / Accepted / Replaced  
**Deciders:**

## Context
What problem or requirement (e.g. PCI segmentation) forces a decision?

## Options
| Option | Pros | Cons | Cost |
|---|---|---|---|
| A. Dedicated CDE cluster | Smallest PCI scope | More clusters to run | |
| B. Shared cluster, dedicated tainted node pool | Cheaper | Control plane + admins in scope | |

## Decision
Chosen option and why.

## Consequences
What changes, who owns it, how it will be validated.
