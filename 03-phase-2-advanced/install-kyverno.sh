#!/usr/bin/env bash
# Install Kyverno with HA admission controller. Pin the chart version you tested.
set -euo pipefail
VERSION=${KYVERNO_CHART_VERSION:?set KYVERNO_CHART_VERSION to a tested chart version}
helm repo add kyverno https://kyverno.github.io/kyverno/
helm repo update
helm upgrade --install kyverno kyverno/kyverno \
  --namespace kyverno --create-namespace \
  --version "$VERSION" \
  --set admissionController.replicas=3 \
  --set backgroundController.replicas=2 \
  --set reportsController.replicas=2 \
  --wait
kubectl get pods -n kyverno
