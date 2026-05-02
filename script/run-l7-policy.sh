#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="zt-lab"
GET_URL="http://sensitive-api/get"
ADMIN_URL="http://sensitive-api/anything/admin"
ANALYTICS_DIR="analytics"
BACKEND_GET_OUTPUT_FILE="${ANALYTICS_DIR}/05-l7-backend-get.txt"
ATTACKER_GET_OUTPUT_FILE="${ANALYTICS_DIR}/06-l7-attacker-get.txt"
BACKEND_ADMIN_OUTPUT_FILE="${ANALYTICS_DIR}/07-l7-backend-admin.txt"
ATTACKER_ADMIN_OUTPUT_FILE="${ANALYTICS_DIR}/08-l7-attacker-admin.txt"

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

run_connectivity_test() {
  local source_name="$1"
  local source_pod="$2"
  local url="$3"
  local output_file="$4"
  local expect_failure="$5"
  local cmd_status=0
  echo "Testing L7 policy ${source_name} -> ${url}"

  # Capture both stdout and stderr so failures are persisted to analytics files.
  set +e
  kubectl exec -n "${NAMESPACE}" "${source_pod}" -- \
    curl -sv --connect-timeout 5 -w "\n" "${url}" 2>&1 \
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

run_http_code_test() {
  local test_name="$1"
  local source_pod="$2"
  local url="$3"
  local output_file="$4"

  echo "Running L7 HTTP code test: ${test_name}"

  set +e
  kubectl exec -n "${NAMESPACE}" "${source_pod}" -- \
    curl --connect-timeout 3 -s -o /dev/null \
    -w "${test_name}: %{http_code}\n" \
    "${url}" 2>&1 | tee "${output_file}"
  set -e
}

run_get_tests() {
  run_connectivity_test \
    "backend-sa GET /get" \
    "${BACKEND_POD}" \
    "${GET_URL}" \
    "${BACKEND_GET_OUTPUT_FILE}" \
    "false"

  run_connectivity_test \
    "attacker-sa GET /get" \
    "${ATTACKER_POD}" \
    "${GET_URL}" \
    "${ATTACKER_GET_OUTPUT_FILE}" \
    "true"
}

run_admin_tests() {
  run_http_code_test \
    "l7 backend-sa GET /anything/admin" \
    "${BACKEND_POD}" \
    "${ADMIN_URL}" \
    "${BACKEND_ADMIN_OUTPUT_FILE}"

  run_http_code_test \
    "l7 attacker-sa GET /anything/admin" \
    "${ATTACKER_POD}" \
    "${ADMIN_URL}" \
    "${ATTACKER_ADMIN_OUTPUT_FILE}"
}

BACKEND_POD="$(get_pod_name backend)"
ATTACKER_POD="$(get_pod_name attacker)"

echo "Backend pod: ${BACKEND_POD}"
echo "Attacker pod: ${ATTACKER_POD}"

mkdir -p "${ANALYTICS_DIR}"

echo "=== L7 tests for /get ==="
run_get_tests

echo "=== L7 tests for /anything/admin ==="
run_admin_tests