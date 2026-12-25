#!/usr/bin/env bash
# Install Falco. Test on a small staging node pool first; check kernel/driver support.
set -euo pipefail
VERSION=${FALCO_CHART_VERSION:?set FALCO_CHART_VERSION to a tested chart version}
DIR=$(cd "$(dirname "$0")" && pwd)
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update
helm upgrade --install falco falcosecurity/falco \
  --namespace falco --create-namespace \
  --version "$VERSION" \
  -f "$DIR/falco-values.yaml" --wait
kubectl get pods -n falco -o wide
echo "Test: kubectl exec into a staging pod and run 'cat /etc/shadow' -> expect a Falco alert."
