#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="zt-lab"
MANIFEST="manifests/02-apps.yaml"
DEPLOYMENTS=("backend" "attacker" "sensitive-api")

echo "Applying application manifest: ${MANIFEST}"
kubectl apply -n "${NAMESPACE}" -f "${MANIFEST}"

for deployment in "${DEPLOYMENTS[@]}"; do
  echo "Waiting for deployment rollout: ${deployment}"
  kubectl rollout status "deployment/${deployment}" -n "${NAMESPACE}" --timeout=120s
done

echo "Deployments ready in namespace: ${NAMESPACE}"
kubectl get deployments -n "${NAMESPACE}"