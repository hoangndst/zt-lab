#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="zt-lab"
TARGET_URL="http://sensitive-api/get"
ANALYTICS_DIR="analytics"
BACKEND_OUTPUT_FILE="${ANALYTICS_DIR}/01-baseline-backend-get.txt"
ATTACKER_OUTPUT_FILE="${ANALYTICS_DIR}/02-baseline-attacker-get.txt"

get_pod_name() {
  local app_label="$1"
  local pod
  pod="$(kubectl get pods -n "${NAMESPACE}" -l "app=${app_label}" -o jsonpath='{.items[0].metadata.name}')"
  if [[ -z "${pod}" ]]; then
    echo "No pod found for app label: ${app_label}" >&2
    exit 1
  fi
  printf '%s\n' "${pod}"
}

run_test() {
  local source_name="$1"
  local source_pod="$2"
  local output_file="$3"
  echo "Testing baseline ${source_name} -> ${TARGET_URL}"
  kubectl exec -n "${NAMESPACE}" "${source_pod}" -- \
    curl -sv --connect-timeout 5 -w "\n" "${TARGET_URL}" \
    | tee "${output_file}"
}

BACKEND_POD="$(get_pod_name backend)"
ATTACKER_POD="$(get_pod_name attacker)"
SENSITIVE_POD="$(get_pod_name sensitive-api)"

echo "Backend pod: ${BACKEND_POD}"
echo "Attacker pod: ${ATTACKER_POD}"
echo "Sensitive API pod: ${SENSITIVE_POD}"

mkdir -p "${ANALYTICS_DIR}"

run_test "backend-sa" "${BACKEND_POD}" "${BACKEND_OUTPUT_FILE}"
run_test "attacker" "${ATTACKER_POD}" "${ATTACKER_OUTPUT_FILE}"
