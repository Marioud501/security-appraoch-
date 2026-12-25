# Secrets: delivery and rotation

> **In one sentence:** keep secrets in a secret manager, give each pod a narrow identity to read
> only its own secret, mount it as a file, and rotate it with a tested procedure.

[← Back to main README](../README.md)

## The flow

```mermaid
flowchart LR
  Owner["Rotation owner"] -->|"1 create new version"| Store["Secret manager"]
  Identity["Pod's scoped identity"] -->|"2 read only its secret"| Store
  Store -->|"3 CSI mount or ESO sync"| File["Mounted secret file"]
  File -->|"4 reload or rolling restart"| Pod["Application pod"]
  Pod -->|"5 health check OK"| Owner
  Owner -->|"6 revoke old version"| Store
```

## Rules

- **Never** put secret values in Git, Helm values, images, command arguments, or logs.
- Kubernetes Secrets are only base64-encoded. Turn on **encryption at rest** ([encryption guide](../examples/kubernetes/encryption.md)).
- Prefer **mounted files** over environment variables — env vars never update in a running process and can leak in diagnostics.
- RBAC: only the consuming workload/controller may `get` a secret. No broad `list`/`watch` on Secrets.
- Use cloud **workload identity** (IRSA, Pod Identity, Azure/GKE Workload Identity), not static keys.

## Choose one delivery model per workload

| Model | How it works | Watch out for |
|---|---|---|
| CSI / provider mount | Pod identity reads secret manager; driver mounts a file | Does the driver refresh in place? How fast? |
| External Secrets Operator (ESO) | ESO copies the provider secret into a Kubernetes Secret | Refresh interval, sync errors, encryption at rest |
| Projected token | Kubernetes issues a short-lived token for a specific audience | Client must reread before expiry |

## Example — ESO reference (no secret value in Git)

```yaml
apiVersion: external-secrets.io/v1beta1   # match your installed ESO version
kind: ExternalSecret
metadata:
  name: transaction-api-credentials
  namespace: payments
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: payments-secret-store
    kind: SecretStore
  target:
    name: transaction-api-credentials
    creationPolicy: Owner
  data:
    - secretKey: database-password
      remoteRef:
        key: <provider-secret-path-or-arn>
        property: password
```

The pod then mounts the resulting Secret read-only with `defaultMode: 0440` — see the volumes in
[secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml), which also shows a
projected token with an explicit `audience` and one-hour expiry.

## Rotation procedure

```mermaid
sequenceDiagram
  participant O as Owner
  participant S as Secret manager
  participant K as ESO / CSI
  participant A as App
  O->>S: Create version B (A still valid)
  K->>S: Refresh
  K->>A: Update mounted file
  A->>A: Reload or rolling restart
  O->>A: Health check with B
  O->>S: Revoke A
  O->>A: Confirm A now fails
```

1. Inventory consumers and owner.
2. Create the new version while the old one stays valid for a short overlap.
3. Wait for the sync; check the version/timestamp **without printing the value**.
4. Reload the app or do a rolling restart.
5. Run an authenticated health check.
6. Revoke the old version and confirm it fails.
7. Record timings. Alert on stale versions, sync failures or auth errors.

On suspected compromise, follow incident response and revoke **immediately** — no overlap.

**Trade-off:** rotation can break apps that cache credentials, and the secret manager/ESO become
dependencies. Measure the real propagation delay and test outage behaviour.
