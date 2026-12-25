#!/usr/bin/env bash
# Usage: ./validate-all.sh <namespace> <serviceaccount-and-service> <port>
set -uo pipefail
NS=${1:?namespace}; APP=${2:?app}; PORT=${3:?port}
DIR=$(cd "$(dirname "$0")" && pwd)
OUT="${EVIDENCE_DIR:-evidence}/$(date +%F)/validation"; mkdir -p "$OUT"
REPORT="$OUT/$NS-$(date +%H%M%S).txt"; rc=0
{
  echo "Context: $(kubectl config current-context)  Namespace: $NS  App: $APP  Date: $(date -Is)"
  echo "--- RBAC";          "$DIR/validate-rbac.sh" "$NS" "$APP" || rc=1
  echo "--- Pod Security";  "$DIR/validate-pod-security.sh" "$NS" || rc=1
  echo "--- Network";       "$DIR/validate-network.sh" "$NS" "$APP" "$PORT" || rc=1
  echo "--- Result: $([[ $rc == 0 ]] && echo ALL PASS || echo FAILURES FOUND)"
} 2>&1 | tee "$REPORT"
echo "Report: $REPORT"
exit $rc
