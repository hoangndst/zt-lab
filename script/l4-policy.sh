#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="zt-lab"
MANIFEST="manifests/10-l4-serviceaccount-policy.yaml"
POLICY_NAME="allow-backend-sa-l4-only"

echo "Resetting existing CiliumNetworkPolicies in ${NAMESPACE}"
kubectl delete cnp --all -n "${NAMESPACE}" --ignore-not-found

echo "Applying L4 policy manifest: ${MANIFEST}"
kubectl apply -n "${NAMESPACE}" -f "${MANIFEST}"

echo "Waiting for policy to be visible: ${POLICY_NAME}"
kubectl wait -n "${NAMESPACE}" --for=create "ciliumnetworkpolicy/${POLICY_NAME}" --timeout=60s

echo "Active CiliumNetworkPolicies in ${NAMESPACE}:"
kubectl get cnp -n "${NAMESPACE}"

echo "Policy details: ${POLICY_NAME}"
kubectl describe cnp "${POLICY_NAME}" -n "${NAMESPACE}"
