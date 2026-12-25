# CIS Benchmarks

> **In one sentence:** the CIS Benchmark is a numbered checklist of secure settings for
> Kubernetes (and for EKS, AKS, GKE, Docker); you scan against it and fix the failures.

[← Back to standards](README.md)

## Which benchmark?

| You run | Use |
|---|---|
| Self-managed Kubernetes (kubeadm etc.) | CIS Kubernetes Benchmark (version matching your K8s) |
| Amazon EKS | CIS Amazon EKS Benchmark |
| Azure AKS | CIS Azure AKS Benchmark |
| Google GKE | CIS GKE Benchmark |
| Docker hosts | CIS Docker Benchmark |

**Level 1** = practical, low-impact settings (start here). **Level 2** = stricter, may affect
operations. On managed clusters, the provider owns control-plane items — collect their evidence.

## Sections of the Kubernetes benchmark

```mermaid
flowchart TB
  CIS["CIS Kubernetes Benchmark"] --> S1["1 Control plane<br/>(API server, etcd, scheduler)"]
  CIS --> S2["2 etcd"]
  CIS --> S3["3 Control-plane config<br/>(auth, audit logging)"]
  CIS --> S4["4 Worker nodes<br/>(kubelet, file permissions)"]
  CIS --> S5["5 Policies<br/>(RBAC, PSS, NetworkPolicy, secrets)"]
```

On managed clusters you mainly own **sections 4 and 5**.

| Section 5 control (examples) | What it means | Where in this repo |
|---|---|---|
| 5.1.1 cluster-admin only where needed | No broad admin bindings | [RBAC example](../../examples/kubernetes/rbac-config-reader.yaml) |
| 5.1.3 minimise wildcards in roles | No `*` verbs/resources | Same |
| 5.1.6 SA tokens only where needed | `automountServiceAccountToken: false` | [Deployment](../../examples/kubernetes/secure-deployment.yaml) |
| 5.2.x pod security | No privileged, root, host namespaces | [PSS guide](pod-security-standards.md) |
| 5.3.2 NetworkPolicy in every namespace | Default deny | [network-policy.yaml](../../examples/kubernetes/network-policy.yaml) |
| 5.4.1 secrets as files, not env vars | Mount secrets | [Secrets guide](../03-secrets-management.md) |

(Exact numbering changes between versions — always check your benchmark's PDF.)

## How to run it

```mermaid
flowchart LR
  V["Record K8s version<br/>+ benchmark version"] --> R["Run kube-bench /<br/>kubescape (staging first)"]
  R --> C["Classify: Pass / Fail /<br/>N/A / Investigate"] --> T["Ticket each Fail"] --> RT["Fix + re-scan"]
```

**kube-bench** (node checks; run as a reviewed Job — it needs host access):

```bash
# EKS example — pick the benchmark that matches your version
kubectl apply -f https://raw.githubusercontent.com/aquasecurity/kube-bench/main/job-eks.yaml   # review it first!
kubectl logs job/kube-bench
kubectl delete job kube-bench
```

**kubescape** (API-level checks, no host access):

```bash
kubescape scan framework cis-v1.23-t1.0.1        # generic Kubernetes
kubescape scan framework cis-eks-t1.2.0          # EKS
kubescape list frameworks                        # see all available
```

## How to assign CIS to your cluster

1. Choose the benchmark and level, and record them (e.g. "CIS EKS v1.5.0, Level 1").
2. Label namespaces: `compliance.example.com/cis: level-1` (see [assigning standards](README.md#how-to-assign-a-standard)).
3. Enforce section-5 rules with Pod Security labels and Kyverno policies.
4. Schedule scans (e.g. weekly CronJob or CI job) and store reports.
5. Every exception needs an owner, reason and expiry.

| Status | Meaning | Evidence |
|---|---|---|
| Pass | Met | Config output / scan report |
| Fail | Not met | Ticket with owner and date |
| Not Applicable | Doesn't apply | Written reason |
| Requires Investigation | Unknown / provider-owned | Owner + date to resolve |

A passing benchmark is **not** a compliance certificate and does not prove application security.
