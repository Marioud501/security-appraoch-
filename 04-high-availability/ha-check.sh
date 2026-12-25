#!/usr/bin/env bash
# Read-only HA check for one namespace. Usage: ./ha-check.sh <namespace>
set -euo pipefail
NS=${1:?namespace}
command -v jq >/dev/null || { echo "jq is required"; exit 1; }

echo "== Deployments with fewer than 2 replicas"
kubectl get deploy -n "$NS" -o json | jq -r '.items[] | select(.spec.replicas < 2) | "\(.metadata.name) replicas=\(.spec.replicas)"'

echo "== Deployments without a matching PDB"
pdb_selectors=$(kubectl get pdb -n "$NS" -o json | jq -c '[.items[].spec.selector.matchLabels]')
kubectl get deploy -n "$NS" -o json | jq -r --argjson p "$pdb_selectors" '
  .items[] | . as $d | select([$p[] | select(. as $s | ($s | to_entries | all(. as $e | $d.spec.selector.matchLabels[$e.key] == $e.value)))] | length == 0)
  | .metadata.name'

echo "== Deployments without topologySpreadConstraints"
kubectl get deploy -n "$NS" -o json | jq -r '.items[] | select(.spec.template.spec.topologySpreadConstraints == null) | .metadata.name'

echo "== Pod count per zone"
for node in $(kubectl get pods -n "$NS" -o jsonpath='{.items[*].spec.nodeName}'); do
  kubectl get node "$node" -o jsonpath='{.metadata.labels.topology\.kubernetes\.io/zone}{"\n"}'
done | sort | uniq -c
