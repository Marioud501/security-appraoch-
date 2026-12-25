#!/usr/bin/env bash
# Read-only Kubernetes inventory. Writes to evidence/<date>/inventory (git-ignored).
# Never collects Secret values.
set -euo pipefail

OUT="${EVIDENCE_DIR:-evidence}/$(date +%F)/inventory"
mkdir -p "$OUT"
echo "Context: $(kubectl config current-context)" | tee "$OUT/context.txt"

run() { local name=$1; shift; echo "-> $name"; "$@" > "$OUT/$name.txt" 2>&1 || echo "   (failed, see file)"; }

run version            kubectl version
run nodes              kubectl get nodes -o wide
run namespaces         kubectl get namespaces --show-labels
run workloads          kubectl get deployments,statefulsets,daemonsets,cronjobs -A
run roles              kubectl get roles,rolebindings -A
run clusterroles       kubectl get clusterroles,clusterrolebindings
run cluster-admins     kubectl get clusterrolebindings -o custom-columns='NAME:.metadata.name,ROLE:.roleRef.name,SUBJECTS:.subjects[*].name' --no-headers
run networkpolicies    kubectl get networkpolicies -A
run serviceaccounts    kubectl get serviceaccounts -A
run secret-names-only  kubectl get secrets -A -o custom-columns='NS:.metadata.namespace,NAME:.metadata.name,TYPE:.type'
run ingresses          kubectl get ingress -A
run services-external  kubectl get svc -A --field-selector spec.type=LoadBalancer
run pod-security       kubectl get pods -A -o custom-columns='NS:.metadata.namespace,NAME:.metadata.name,SA:.spec.serviceAccountName,HOSTNET:.spec.hostNetwork,HOSTPID:.spec.hostPID,PRIV:.spec.containers[*].securityContext.privileged,IMAGE:.spec.containers[*].image'

grep -E 'cluster-admin' "$OUT/cluster-admins.txt" > "$OUT/FLAG-cluster-admin.txt" || true
awk 'NR==1 || $4 ~ /true/ || $5 ~ /true/ || $6 ~ /true/' "$OUT/pod-security.txt" > "$OUT/FLAG-privileged-pods.txt" || true
kubectl get ns --no-headers -o custom-columns=N:.metadata.name | while read -r ns; do
  [ "$(kubectl get networkpolicy -n "$ns" --no-headers 2>/dev/null | wc -l)" -eq 0 ] && echo "$ns"
done > "$OUT/FLAG-namespaces-without-networkpolicy.txt"

echo "Done. Review FLAG-* files in $OUT"
