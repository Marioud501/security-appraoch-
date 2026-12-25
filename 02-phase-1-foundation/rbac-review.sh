#!/usr/bin/env bash
# Read-only RBAC review. Output: evidence/<date>/rbac (git-ignored).
set -euo pipefail
command -v jq >/dev/null || { echo "jq is required"; exit 1; }
OUT="${EVIDENCE_DIR:-evidence}/$(date +%F)/rbac"
mkdir -p "$OUT"

echo "== Subjects bound to cluster-admin" | tee "$OUT/cluster-admin.txt"
kubectl get clusterrolebindings -o json | jq -r '
  .items[] | select(.roleRef.name=="cluster-admin")
  | "\(.metadata.name): \([.subjects[]? | "\(.kind)/\(.name)"] | join(", "))"' | tee -a "$OUT/cluster-admin.txt"

echo "== Roles/ClusterRoles with wildcard verbs or resources" | tee "$OUT/wildcards.txt"
for kind in clusterroles roles; do
  kubectl get "$kind" -A -o json | jq -r --arg k "$kind" '
    .items[] | select(.metadata.name | startswith("system:") | not)
    | select([.rules[]? | (.verbs[]?, .resources[]?)] | index("*"))
    | "\($k) \(.metadata.namespace // "-")/\(.metadata.name)"'
done | tee -a "$OUT/wildcards.txt"

echo "== Roles that can read Secrets" | tee "$OUT/secret-readers.txt"
for kind in clusterroles roles; do
  kubectl get "$kind" -A -o json | jq -r --arg k "$kind" '
    .items[] | select(.metadata.name | startswith("system:") | not)
    | select([.rules[]? | select((.resources // []) | index("secrets") or index("*"))
              | .verbs[]?] | (index("get") or index("list") or index("watch") or index("*")))
    | "\($k) \(.metadata.namespace // "-")/\(.metadata.name)"'
done | tee -a "$OUT/secret-readers.txt"

echo "== Pods with API token mounted (check if they really need it)" | tee "$OUT/token-mounts.txt"
kubectl get pods -A -o json | jq -r '
  .items[] | select(.metadata.namespace | test("^kube-") | not)
  | select(.spec.automountServiceAccountToken != false)
  | "\(.metadata.namespace)/\(.metadata.name) sa=\(.spec.serviceAccountName)"' | tee -a "$OUT/token-mounts.txt"

echo "Saved to $OUT. Create a ticket for every line that is not justified."
