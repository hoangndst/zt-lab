#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="zt-lab"
IMAGE="fortio/fortio"
ANALYTICS_DIR="analytics"
ALLOWED_OUTPUT="${ANALYTICS_DIR}/09-fortio-backend-get.txt"
DENIED_OUTPUT="${ANALYTICS_DIR}/10-fortio-backend-admin.txt"

mkdir -p "${ANALYTICS_DIR}"

run_fortio() {
  local pod_name="$1"
  local qps="$2"
  local total_requests="$3"
  local url="$4"
  local output_file="$5"

  kubectl run "${pod_name}" \
    -n "${NAMESPACE}" \
    --rm -i \
    --restart=Never \
    --image="${IMAGE}" \
    --overrides='{"apiVersion":"v1","spec":{"serviceAccountName":"backend-sa"}}' \
    -- load -qps "${qps}" -n "${total_requests}" "${url}" 2>&1 \
    | tee "${output_file}"
}

echo "Running Fortio benchmark for an allowed endpoint request"
run_fortio "bench" "10" "100" "http://sensitive-api/get" "${ALLOWED_OUTPUT}"

echo "Running Fortio benchmark for a denied endpoint request"
run_fortio "bench-denied" "5" "20" "http://sensitive-api/anything/admin" "${DENIED_OUTPUT}"