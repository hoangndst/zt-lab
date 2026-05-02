#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="zt-lab"
TARGET_URL="http://sensitive-api/get"
ANALYTICS_DIR="analytics"
BACKEND_OUTPUT_FILE="${ANALYTICS_DIR}/03-l4-backend-get.txt"
ATTACKER_OUTPUT_FILE="${ANALYTICS_DIR}/04-l4-attacker-get.txt"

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
  local expect_failure="$4"
  local cmd_status=0
  echo "Testing L4 policy ${source_name} -> ${TARGET_URL}"

  # Capture both stdout and stderr so failures are persisted to analytics files.
  set +e
  kubectl exec -n "${NAMESPACE}" "${source_pod}" -- \
    curl -sv --connect-timeout 5 -w "\n" "${TARGET_URL}" 2>&1 \
    | tee "${output_file}"
  cmd_status=${PIPESTATUS[0]}
  set -e

  if [[ "${expect_failure}" == "true" ]]; then
    if [[ "${cmd_status}" -eq 0 ]]; then
      echo "Expected request to be denied for ${source_name}, but it succeeded." >&2
      return 1
    fi
    echo "Request from ${source_name} was denied as expected."
    return 0
  fi

  if [[ "${cmd_status}" -ne 0 ]]; then
    echo "Unexpected failure for ${source_name} (exit code ${cmd_status})." >&2
    return "${cmd_status}"
  fi
}

BACKEND_POD="$(get_pod_name backend)"
ATTACKER_POD="$(get_pod_name attacker)"

echo "Backend pod: ${BACKEND_POD}"
echo "Attacker pod: ${ATTACKER_POD}"

mkdir -p "${ANALYTICS_DIR}"

run_test "backend-sa" "${BACKEND_POD}" "${BACKEND_OUTPUT_FILE}" "false"
run_test "attacker" "${ATTACKER_POD}" "${ATTACKER_OUTPUT_FILE}" "true"
