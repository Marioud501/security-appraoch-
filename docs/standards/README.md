# Security standards for Kubernetes

> **In one sentence:** a security standard is an agreed checklist. You pick which standards
> apply, **label** the Kubernetes parts they cover, **enforce** their rules with policies, and
> **scan** regularly to prove it.

[← Back to main README](../../README.md)

## Which standard is for what?

| Standard | What it is | Mandatory? | Use it for | Guide |
|---|---|---|---|---|
| **Pod Security Standards (PSS)** | Kubernetes' built-in pod safety levels | Built in | Every namespace | [pod-security-standards.md](pod-security-standards.md) |
| **CIS Benchmarks** | Detailed technical config checklists | Best practice (often required by auditors) | Cluster, nodes, EKS/AKS/GKE, Docker | [cis-benchmarks.md](cis-benchmarks.md) |
| **NSA/CISA Hardening Guide** | Government Kubernetes hardening advice | Guidance | Quick hardening baseline | [nsa-cisa.md](nsa-cisa.md) |
| **PCI DSS v4.0.1** | Card-payment industry requirements | **Yes** if you store/process/transmit card data | Payment namespaces and anything connected | [pci-dss.md](pci-dss.md) |
| **NIST (CSF 2.0, SP 800-190)** | Risk framework + container security guide | Guidance (US gov contracts may require) | Organising the programme | [nist.md](nist.md) |
| **ISO 27001 / SOC 2** | Management-system certification / audit report | Contract-driven | Proving security to customers | [iso27001-soc2.md](iso27001-soc2.md) |

```mermaid
flowchart TB
  subgraph Technical["Technical — what to configure"]
    PSS["Pod Security Standards"]
    CIS["CIS Benchmarks"]
    NSA["NSA/CISA guide"]
  end
  subgraph Business["Business / compliance — what to prove"]
    PCI["PCI DSS"]
    NIST["NIST CSF / 800-190"]
    ISO["ISO 27001 / SOC 2"]
  end
  Technical -->|"evidence satisfies"| Business
```

**Key idea:** technical standards tell you *how* to configure Kubernetes. Compliance standards
tell you *what outcome* you must prove. One control (e.g. "no wildcard RBAC") usually counts as
evidence for several standards at once.

## How to assign a standard

```mermaid
flowchart LR
  A["1 Decide scope<br/>(which apps / data)"] --> B["2 Label namespaces<br/>compliance.example.com/*"]
  B --> C["3 Pod Security level<br/>per namespace"]
  C --> D["4 Policies select<br/>labelled namespaces"]
  D --> E["5 Scan with the<br/>matching framework"]
  E --> F["6 Store evidence +<br/>review exceptions"]
  F -. "repeat on schedule" .-> E
```

### Step 1 — Decide scope (with your compliance owner)

Ask for each application: *Does it touch card data? Personal data? Is it production?* Write the
answer in an inventory. Example:

| Namespace | Card data? | Standards |
|---|---|---|
| `payments` | Yes — processes cards | PSS restricted, CIS, PCI DSS |
| `wallet` | Connected to payments | PSS restricted, CIS, PCI DSS (connected) |
| `reporting` | No | PSS baseline, CIS |
| `dev-*` | No | PSS baseline |

### Step 2 — Label namespaces

Labels make the decision visible to people *and* tools. Use one label per standard:

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: payments
  labels:
    compliance.example.com/pci-dss: "in-scope"     # in-scope | connected | out-of-scope
    compliance.example.com/cis: "level-1"
    data-classification: "cardholder"
    pod-security.kubernetes.io/enforce: restricted
    pod-security.kubernetes.io/warn: restricted
    pod-security.kubernetes.io/audit: restricted
```

Full file: [namespace-compliance-labels.yaml](../../examples/standards/namespace-compliance-labels.yaml).
Replace `example.com` with your own domain.

```bash
# Who is in PCI scope?
kubectl get namespaces -l compliance.example.com/pci-dss=in-scope
```

### Step 3 — Apply the Pod Security level

The `pod-security.kubernetes.io/*` labels above *are* the assignment — Kubernetes enforces them
with no extra tools. In-scope namespaces should reach `restricted`.

### Step 4 — Enforce standard-specific rules with policies

Policies use a `namespaceSelector` so they apply **only** where the standard is assigned. Tag
each policy with the standard and control ID so reports map back to requirements.

```yaml
apiVersion: kyverno.io/v1
kind: ClusterPolicy
metadata:
  name: pci-require-approved-registry
  annotations:
    policies.kyverno.io/category: "PCI DSS"
    compliance.example.com/controls: "PCI-DSS 6.3.2, CIS-K8s 5.5.1"
spec:
  validationFailureAction: Audit
  rules:
    - name: approved-registry-only
      match:
        any:
          - resources:
              kinds: [Pod]
              namespaceSelector:
                matchLabels:
                  compliance.example.com/pci-dss: in-scope
      validate:
        message: "PCI namespaces may only use images from the approved registry."
        pattern:
          spec:
            containers:
              - image: "<account>.dkr.ecr.<region>.amazonaws.com/*"
```

More rules: [kyverno-pci-policies.yaml](../../examples/standards/kyverno-pci-policies.yaml).

### Step 5 — Scan with the matching framework

| Standard | Command |
|---|---|
| CIS (nodes) | `kube-bench run --benchmark eks-1.5.0` (pick the version for your platform) |
| CIS / NSA / MITRE | `kubescape scan framework cis-v1.23-t1.0.1` · `kubescape scan framework nsa` |
| PCI scope only | `kubescape scan framework nsa --include-namespaces payments,wallet` |
| Policy results | `kubectl get policyreport -A` (Kyverno) |

### Step 6 — Keep evidence

Store scan output, policy reports, and exception approvals (owner + expiry) in an access-controlled
location, with date and benchmark version. Auditors want **evidence over time**, not one scan.

## Important

- Passing a scan is **not** certification. PCI scope and compliance are decided by your compliance owner / QSA.
- Kubernetes controls do not replace application security (authorisation, transaction integrity, input validation).
- Start every enforcement in audit/warn mode, fix, then enforce.
