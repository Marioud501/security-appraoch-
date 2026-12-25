# Runbook: secret rotation

Background: [secrets guide](../../docs/03-secrets-management.md). Never print secret values.

| # | Step | Command / action | Check |
|---|---|---|---|
| 1 | Identify consumers and owner | `kubectl get externalsecret -A` / inventory | List complete |
| 2 | Create new version (old stays valid) | Secret manager console / CLI | New version ID recorded |
| 3 | Force or wait for sync | `kubectl annotate externalsecret <name> -n <ns> force-sync=$(date +%s) --overwrite` | `kubectl get externalsecret <name> -n <ns>` shows `SecretSynced` |
| 4 | Confirm Kubernetes Secret changed (no values) | `kubectl get secret <name> -n <ns> -o jsonpath='{.metadata.resourceVersion}'` | Value changed |
| 5 | Reload app | App reload, or `kubectl rollout restart deploy/<app> -n <ns>` | `kubectl rollout status ...` OK |
| 6 | Health check | Synthetic transaction / health endpoint | Success |
| 7 | Revoke old version | Secret manager / database | Old credential fails |
| 8 | Record | Timings and evidence link in ticket | Done |

**Compromise?** Skip the overlap: revoke immediately and follow [incident response](incident-response.md).
