# Failure drills (staging first)

Owners and rollback steps must be present. Record start/end time and result in the evidence store.

| # | Drill | How | Expected result | Pass? |
|---|---|---|---|---|
| 1 | Drain a node | `kubectl drain <node> --ignore-daemonsets --delete-emptydir-data` | PDB respected; service stays up | |
| 2 | Lose a zone | Cordon + drain all nodes of one zone | Pods reschedule within SLO | |
| 3 | Kyverno down | `kubectl scale deploy -n kyverno kyverno-admission-controller --replicas=0` | Documented fail-open/closed behaviour; running pods unaffected. **Scale back afterwards.** | |
| 4 | NetworkPolicy blocks a dependency | Remove one allow policy in staging | Alert/synthetic check fails; re-apply restores | |
| 5 | Secret store unreachable | Block egress to secret manager in staging | Running pods keep working; failure is alerted | |
| 6 | Registry / CI unavailable | Block registry in staging | Running pods unaffected; deploys pause | |
| 7 | Falco missing on new node | Add node without Falco toleration | Coverage alert fires | |
