#!/usr/bin/env bash
# Usage: ./validate-rbac.sh <namespace> <serviceaccount>
# Requires impersonation rights for the operator running it.
set -uo pipefail
NS=${1:?namespace}; SA=${2:?serviceaccount}
AS="system:serviceaccount:$NS:$SA"; fail=0

expect() { # expect <yes|no> <verb> <resource> [namespace]
  local want=$1 verb=$2 res=$3 ns=${4:-$NS}
  got=$(kubectl auth can-i "$verb" "$res" -n "$ns" --as="$AS" 2>/dev/null || true)
  if [[ $got == "$want" ]]; then echo "PASS  $verb $res -n $ns = $got"
  else echo "FAIL  $verb $res -n $ns = $got (expected $want)"; fail=1; fi
}

# Default expectation for an ordinary app: no Kubernetes API rights.
expect no get secrets
expect no list secrets
expect no create pods
expect no create rolebindings
expect no get secrets kube-system
expect no '*' '*'
# Add 'expect yes ...' lines for rights the app really needs.

exit $fail
