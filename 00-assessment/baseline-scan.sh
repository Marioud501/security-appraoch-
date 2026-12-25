#!/usr/bin/env bash
# Read-only baseline scan with kubescape (API checks, no host access).
# Usage: ./baseline-scan.sh [framework...]   default: nsa cis-v1.23-t1.0.1
# For EKS use: cis-eks-t1.2.0   List all: kubescape list frameworks
# Node-level CIS checks (kube-bench) need host access: run them only as an approved Job.
set -euo pipefail
command -v kubescape >/dev/null || { echo "Install kubescape first: https://kubescape.io"; exit 1; }

OUT="${EVIDENCE_DIR:-evidence}/$(date +%F)/scans"
mkdir -p "$OUT"
FRAMEWORKS=("${@:-nsa cis-v1.23-t1.0.1}")
for fw in ${FRAMEWORKS[*]}; do
  echo "-> $fw"
  kubescape scan framework "$fw" --format json --output "$OUT/$fw.json" || true
  kubescape scan framework "$fw" --format pretty-printer > "$OUT/$fw.txt" 2>&1 || true
done
echo "Reports in $OUT. Copy each failed control into 00-assessment/risk-register.csv"
