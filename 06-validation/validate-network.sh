#!/usr/bin/env bash
# Usage: ./validate-network.sh <namespace> <service> <port>
# Creates short-lived hardened test pods and deletes them afterwards.
set -uo pipefail
NS=${1:?namespace}; SVC=${2:?service}; PORT=${3:?port}
IMG=${TEST_IMAGE:-busybox:1.36}
OTHER=netpol-test-$RANDOM; fail=0
OVR='{"spec":{"securityContext":{"runAsNonRoot":true,"runAsUser":10001,"seccompProfile":{"type":"RuntimeDefault"}},"containers":[{"name":"t","image":"'"$IMG"'","command":["sleep","60"],"securityContext":{"allowPrivilegeEscalation":false,"capabilities":{"drop":["ALL"]}}}]}}'

cleanup() { kubectl delete pod nettest -n "$NS" --ignore-not-found >/dev/null; kubectl delete ns "$OTHER" --ignore-not-found --wait=false >/dev/null; }
trap cleanup EXIT

kubectl run nettest -n "$NS" --image="$IMG" --restart=Never --overrides="$OVR" >/dev/null
kubectl wait -n "$NS" --for=condition=Ready pod/nettest --timeout=60s >/dev/null

if kubectl exec -n "$NS" nettest -- nslookup "$SVC.$NS.svc.cluster.local" >/dev/null 2>&1; then
  echo "PASS  DNS works inside $NS"; else echo "FAIL  DNS blocked inside $NS"; fail=1; fi

kubectl create ns "$OTHER" >/dev/null
kubectl run nettest -n "$OTHER" --image="$IMG" --restart=Never --overrides="$OVR" >/dev/null
kubectl wait -n "$OTHER" --for=condition=Ready pod/nettest --timeout=60s >/dev/null
if kubectl exec -n "$OTHER" nettest -- nc -z -w 3 "$SVC.$NS.svc.cluster.local" "$PORT" >/dev/null 2>&1; then
  echo "FAIL  unrelated namespace CAN reach $SVC:$PORT"; fail=1
else
  echo "PASS  unrelated namespace blocked from $SVC:$PORT"
fi
exit $fail
