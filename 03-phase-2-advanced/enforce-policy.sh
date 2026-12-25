#!/usr/bin/env bash
# Switch a Kyverno ClusterPolicy between Audit and Enforce.
# Usage: ./enforce-policy.sh <policy-name> [Enforce|Audit]
set -euo pipefail
POLICY=${1:?policy name}; ACTION=${2:-Enforce}
[[ $ACTION =~ ^(Enforce|Audit)$ ]] || { echo "Enforce or Audit"; exit 1; }
echo "Current violations for $POLICY:"
kubectl get policyreport -A -o json | jq -r --arg p "$POLICY" \
  '.items[].results[]? | select(.policy==$p and .result=="fail") | "\(.resources[0].namespace)/\(.resources[0].name)"' | sort -u
read -r -p "Set $POLICY to $ACTION? [y/N] " ok
[[ $ok == y ]] || exit 0
kubectl patch clusterpolicy "$POLICY" --type merge -p "{\"spec\":{\"validationFailureAction\":\"$ACTION\"}}"
echo "Done. Rollback: ./enforce-policy.sh $POLICY $([[ $ACTION == Enforce ]] && echo Audit || echo Enforce)"
