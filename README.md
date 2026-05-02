# Zero-Trust Cilium Lab

Hands-on lab for validating zero-trust network controls in Kubernetes using Cilium `CiliumNetworkPolicy` at L4 and L7.

## What this lab demonstrates

- Baseline connectivity (no restrictive policy)
- L4 policy enforcement by workload identity (service account) and transport (`TCP/8080`)
- L7 HTTP policy enforcement by method and path (for example `GET /get`)
- Benchmark evidence using Fortio for both allowed and denied traffic

## Project structure

- `manifests/` - namespace, service accounts, workloads, and Cilium policies
- `script/` - automation scripts for setup, policy rollout, tests, and analytics
- `analytics/` - captured outputs from connectivity tests and Fortio runs
- `RUN.md` - tutorial and execution log

## Quick start

```bash
make setup
make baseline
make l4-policy && make run-l4
make l7-policy && make run-l7
make fortio
```

Use `make help` to see all available targets.