# 07 — Operations (keep it secure every week)

> **Goal:** security is a routine, not a project. Scheduled scans, reviews, rotation and
> incident response, each with an owner.

[← 06-validation](../06-validation/README.md) · [Back to main README](../README.md)

```mermaid
flowchart LR
  W["Weekly<br/>scan + alerts review"] --> M["Monthly<br/>patch images, exceptions"]
  M --> Q["Quarterly<br/>access review, drills, rotation test"]
  Q --> Y["Yearly / big change<br/>re-assess (00), pentest"]
  Y -.-> W
```

## Files

| File | Purpose |
|---|---|
| [scheduled-scan-cronjob.yaml](scheduled-scan-cronjob.yaml) | Weekly in-cluster kubescape scan |
| [runbooks/secret-rotation.md](runbooks/secret-rotation.md) | Step-by-step rotation |
| [runbooks/incident-response.md](runbooks/incident-response.md) | What to do when an alert fires |
| [exception-register.csv](exception-register.csv) | Approved exceptions with expiry |

## Calendar

| When | Task | How | Evidence |
|---|---|---|---|
| Weekly | Compliance scan | CronJob below or `00-assessment/baseline-scan.sh` | Scan report |
| Weekly | Review Falco / policy alerts | `kubectl get policyreport -A` | Triage notes |
| Monthly | Rebuild images on patched base, re-scan | CI | Scan results |
| Monthly | Review expired exceptions | `exception-register.csv` | Updated register |
| Quarterly | RBAC access review | `02-phase-1-foundation/rbac-review.sh` | Signed review |
| Quarterly | Secret rotation test | [runbook](runbooks/secret-rotation.md) | Timings |
| Quarterly | Failure drills | `04-high-availability/failure-drills.md` | Drill results |
| Every change | Validation | `06-validation/validate-all.sh` | Report |
| Yearly / major change | Re-run 00-assessment; penetration test | — | Reports |

## Install the scheduled scan

```bash
kubectl apply -f 07-operations/scheduled-scan-cronjob.yaml
kubectl create job --from=cronjob/compliance-scan manual-scan -n security-scans   # test now
kubectl logs -n security-scans job/manual-scan
```

Ship results to your access-controlled log/evidence store — do not leave them only in pod logs.
