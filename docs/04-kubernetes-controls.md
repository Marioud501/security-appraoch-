# Kubernetes controls with copy-ready examples

> **In one sentence:** label namespaces, give each app its own identity with minimum rights,
> run pods with a hardened template, and block all network traffic except what is needed.

[← Back to main README](../README.md)

```mermaid
flowchart LR
  NS["1 Namespace +<br/>Pod Security labels"] --> RBAC["2 ServiceAccount +<br/>narrow RBAC"]
  RBAC --> WL["3 Hardened<br/>workload"] --> NP["4 Default-deny<br/>NetworkPolicy"]
  NP --> ADM["5 Admission policy<br/>(Kyverno)"] --> HA["6 Availability<br/>(PDB, spread)"]
  HA --> V["7 Validate"]
```

Replace placeholders, test in staging, and never apply samples straight to production.

## 1. Namespace and Pod Security Admission

```mermaid
flowchart LR
  Warn["warn + audit: restricted<br/>(see violations)"] --> Fix["Fix workloads"]
  Fix --> Base["enforce: baseline"] --> Restr["enforce: restricted"]
```

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: payments
  labels:
    owner: payments-platform
    environment: production
    pod-security.kubernetes.io/audit: restricted
    pod-security.kubernetes.io/warn: restricted
    pod-security.kubernetes.io/enforce: baseline   # raise to restricted after testing
    pod-security.kubernetes.io/enforce-version: <supported-kubernetes-minor>
```

| Label | Effect |
|---|---|
| `audit` | Writes violations to the audit log |
| `warn` | Shows a warning to whoever applies the manifest |
| `enforce` | Rejects pods that violate the level |

More: [Pod Security Standards](standards/pod-security-standards.md).

## 2. ServiceAccount and RBAC

```mermaid
flowchart LR
  SA["ServiceAccount<br/>config-reader"] -->|RoleBinding| Role["Role: get/list/watch<br/>configmaps in one namespace"]
  Role --> OK["✅ read configmaps"]
  Role -.-> NO["❌ secrets, pods, other namespaces"]
```

- Most apps do **not** call the Kubernetes API: use `automountServiceAccountToken: false` and no binding.
- A controller that needs the API gets a namespaced Role with explicit resources and verbs. Avoid `*`.
- Kubernetes RBAC does not control cloud IAM — use workload identity for that.

File: [rbac-config-reader.yaml](../examples/kubernetes/rbac-config-reader.yaml)

```bash
SA=system:serviceaccount:app-example:config-reader
kubectl auth can-i list configmaps -n app-example --as=$SA   # yes
kubectl auth can-i get secrets     -n app-example --as=$SA   # no
kubectl auth can-i create pods     -n app-example --as=$SA   # no
```

## 3. Hardened workload

File: [secure-deployment.yaml](../examples/kubernetes/secure-deployment.yaml)

| Setting | Why |
|---|---|
| `runAsNonRoot: true`, `runAsUser: 10001` | Process is not root |
| `allowPrivilegeEscalation: false` | Cannot gain more privileges |
| `capabilities.drop: [ALL]` | Removes Linux super-powers |
| `seccompProfile: RuntimeDefault` | Blocks dangerous system calls |
| `readOnlyRootFilesystem: true` + `emptyDir` `/tmp` | Attacker cannot write tools to disk |
| `automountServiceAccountToken: false` | No Kubernetes API token for the app |
| Image by `@sha256:` digest | The image cannot silently change |
| `resources.requests/limits` | Fair scheduling, no resource exhaustion |
| `readinessProbe` / `livenessProbe` | Traffic only when ready; restart if stuck (never tie liveness to a database) |

## 4. Network segmentation

```mermaid
flowchart LR
  GW["gateway<br/>(edge namespace)"] -->|"TCP 8080 ✅"| API["transaction-api"]
  API -->|"DNS 53 ✅"| DNS["kube-dns"]
  API -.->|"❌ until approved"| Ledger["ledger"]
  Other["any other pod"] -.->|"❌"| API
```

1. Draw the real flows. 2. Confirm your CNI enforces NetworkPolicy. 3. Apply default-deny in
staging. 4. Add one allow per approved flow. 5. Test allowed and blocked paths.

File: [network-policy.yaml](../examples/kubernetes/network-policy.yaml) (default deny + DNS). Ingress allow example:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: api-from-gateway
  namespace: payments
spec:
  podSelector:
    matchLabels: { app: transaction-api }
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector:
            matchLabels: { purpose: edge }
          podSelector:
            matchLabels: { app: gateway }
      ports: [{ protocol: TCP, port: 8080 }]
```

NetworkPolicy filters traffic; it does **not** encrypt it. Standard policies have no FQDN rules —
use an egress gateway or CNI feature for external payment providers.

## 5. Admission policy (Kyverno, start in Audit)

```yaml
apiVersion: kyverno.io/v1
kind: ClusterPolicy
metadata:
  name: require-nonroot-and-no-escalation
spec:
  validationFailureAction: Audit   # change to Enforce after violations are fixed
  background: true
  rules:
    - name: require-nonroot
      match:
        any:
          - resources: { kinds: [Pod] }
      validate:
        message: "Pods must set runAsNonRoot=true."
        pattern:
          spec:
            securityContext:
              runAsNonRoot: true
    - name: block-privilege-escalation
      match:
        any:
          - resources: { kinds: [Pod] }
      validate:
        message: "Containers must disable privilege escalation."
        foreach:
          - list: "request.object.spec.containers[]"
            pattern:
              securityContext:
                allowPrivilegeEscalation: false
```

To apply policies only to namespaces under a standard (e.g. PCI), see
[assigning standards](standards/README.md#how-to-assign-a-standard).

## 6. Availability: PDB and zone spread

```yaml
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: transaction-api
  namespace: payments
spec:
  minAvailable: 2
  selector:
    matchLabels: { app: transaction-api }
```

Add to the Deployment pod spec:

```yaml
topologySpreadConstraints:
  - maxSkew: 1
    topologyKey: topology.kubernetes.io/zone
    whenUnsatisfiable: DoNotSchedule
    labelSelector:
      matchLabels: { app: transaction-api }
```

## 7. Validate before and after every change

```bash
kubectl apply --dry-run=server -f reviewed-manifest.yaml
kubectl diff -f reviewed-manifest.yaml
kubectl rollout status deployment/transaction-api -n payments
kubectl get events -n payments --sort-by=.lastTimestamp
```

Write the expected result first. Roll back by reverting the Git commit, not by editing live objects.

## Encryption

At-rest and in-transit encryption: [encryption.md](../examples/kubernetes/encryption.md).
