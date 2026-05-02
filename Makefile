# Makefile for zero-trust-cilium-lab

SHELL := /usr/bin/env bash
SCRIPT_DIR := ./script

.DEFAULT_GOAL := help

.PHONY: help setup namespace service-accounts applications baseline \
	l4-policy l7-policy run-l4 run-l7 fortio

help: ## Show available targets
	@printf "Available targets:\n"
	@grep -E '^[a-zA-Z0-9_-]+:.*##' Makefile | sed 's/:.*##/: /' | sort

setup: namespace service-accounts applications ## Bootstrap namespace, SAs, and apps

namespace: ## Apply namespace manifest
	$(SCRIPT_DIR)/namespace.sh

service-accounts: ## Apply service account manifest
	$(SCRIPT_DIR)/sa.sh

applications: ## Apply application deployments
	$(SCRIPT_DIR)/app.sh

baseline: ## Run baseline connectivity tests
	$(SCRIPT_DIR)/run-baseline.sh

l4-policy: ## Apply L4 policy
	$(SCRIPT_DIR)/l4-policy.sh

l7-policy: ## Apply L7 policy
	$(SCRIPT_DIR)/l7-policy.sh

run-l4: ## Run connectivity tests under L4 policy
	$(SCRIPT_DIR)/run-l4-policy.sh

run-l7: ## Run connectivity tests under L7 policy
	$(SCRIPT_DIR)/run-l7-policy.sh

fortio: ## Run Fortio analytics benchmarks
	$(SCRIPT_DIR)/run-fortio-analytics.sh