#!/usr/bin/env bash
# Set Pod Security enforce level on a namespace.
# Usage: ./apply-pod-security.sh <namespace> <baseline|restricted> [--apply]
# Without --apply it only previews (server dry-run) and lists pods that would violate.
set -euo pipefail
NS=${1:?namespace}; LEVEL=${2:?baseline|restricted}; MODE=${3:-}
[[ $LEVEL =~ ^(baseline|restricted)$ ]] || { echo "level must be baseline or restricted"; exit 1; }

echo "Current labels:"; kubectl get ns "$NS" --show-labels
echo; echo "Preview (pods listed in warnings would violate $LEVEL):"
kubectl label --dry-run=server --overwrite ns "$NS" "pod-security.kubernetes.io/enforce=$LEVEL"

if [[ $MODE == "--apply" ]]; then
  kubectl label --overwrite ns "$NS" \
    "pod-security.kubernetes.io/enforce=$LEVEL" \
    "pod-security.kubernetes.io/warn=restricted" \
    "pod-security.kubernetes.io/audit=restricted"
  echo "Applied. Rollback: re-run with the previous level and --apply."
else
  echo; echo "Dry-run only. Add --apply to enforce."
fi
