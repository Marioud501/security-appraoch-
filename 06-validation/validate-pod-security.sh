#!/usr/bin/env bash
# Usage: ./validate-pod-security.sh <namespace>
# Uses server-side dry-run: nothing is created.
set -uo pipefail
NS=${1:?namespace}; DIR=$(cd "$(dirname "$0")" && pwd); fail=0

if kubectl apply --dry-run=server -n "$NS" -f "$DIR/test-pods/bad-pod.yaml" >/dev/null 2>&1; then
  echo "FAIL  bad pod was ACCEPTED in $NS (Pod Security / policy not enforcing)"; fail=1
else
  echo "PASS  bad pod REJECTED in $NS"
fi

if out=$(kubectl apply --dry-run=server -n "$NS" -f "$DIR/test-pods/good-pod.yaml" 2>&1); then
  echo "PASS  good pod ACCEPTED in $NS"
else
  echo "FAIL  good pod REJECTED in $NS: $out"; fail=1
fi
exit $fail
