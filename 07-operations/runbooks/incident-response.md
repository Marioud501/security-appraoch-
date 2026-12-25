# Runbook: security incident (Kubernetes)

```mermaid
flowchart LR
  A["Alert"] --> B["Triage<br/>real?"] --> C["Contain"] --> D["Preserve evidence"] --> E["Eradicate + recover"] --> F["Lessons learned"]
```

| # | Step | Example commands | Notes |
|---|---|---|---|
| 1 | Triage: who, what, where | `kubectl get pod <pod> -n <ns> -o wide`; `kubectl describe pod ...` | Open incident ticket; notify incident commander |
| 2 | Contain network | Apply a deny-all NetworkPolicy selecting the pod label (`podSelector: {matchLabels: {quarantine: "true"}}`), then `kubectl label pod <pod> -n <ns> quarantine=true` | Keep the pod running for evidence |
| 3 | Remove from traffic | `kubectl label pod <pod> -n <ns> app-` (detaches it from Service/Deployment) | Deployment starts a clean replacement |
| 4 | Contain identity | Revoke/rotate secrets and cloud roles the pod used | See [secret rotation](secret-rotation.md) |
| 5 | Preserve evidence | `kubectl logs <pod> -n <ns> > ...`; node snapshot via cloud; Falco + audit logs | Store in access-controlled evidence store only |
| 6 | Isolate node if needed | `kubectl cordon <node>` | Drain only after evidence is captured |
| 7 | Eradicate + recover | Fix image/config, redeploy signed digest via GitOps | Validate with `06-validation` |
| 8 | Lessons learned | Add risk register rows and policies | Within 5 working days |

If card data may be involved, inform the compliance owner immediately — PCI DSS 12.10 requires a
defined response including notification duties.
