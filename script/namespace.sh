#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="zt-lab"
MANIFEST="manifests/00-namespace.yaml"

echo "Applying namespace manifest: ${MANIFEST}"
kubectl apply -f "${MANIFEST}"

echo "Namespace status: ${NAMESPACE}"
kubectl get namespace "${NAMESPACE}" -o wide