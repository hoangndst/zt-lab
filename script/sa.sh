#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="zt-lab"
MANIFEST="manifests/01-service-accounts.yaml"
SERVICE_ACCOUNTS=("backend-sa" "attacker-sa" "sensitive-api-sa")

echo "Applying service account manifest: ${MANIFEST}"
kubectl apply -n "${NAMESPACE}" -f "${MANIFEST}"

for sa in "${SERVICE_ACCOUNTS[@]}"; do
  echo "Verifying service account: ${sa}"
  kubectl get serviceaccount "${sa}" -n "${NAMESPACE}" >/dev/null
done

echo "Service accounts are present in namespace: ${NAMESPACE}"
kubectl get serviceaccounts -n "${NAMESPACE}"
