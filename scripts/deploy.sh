#!/usr/bin/env bash
# =====================================================================
# deploy.sh
# Convenience wrapper to init/plan/apply for a given environment.
#
# Usage:
#   ./scripts/deploy.sh <environment> [-auto-approve]
#
# Example:
#   ./scripts/deploy.sh dev
#   ./scripts/deploy.sh prod -auto-approve
# =====================================================================

set -euo pipefail

ENVIRONMENT="${1:?Usage: $0 <environment: dev|stage|prod> [-auto-approve]}"
AUTO_APPROVE_FLAG="${2:-}"

if [[ ! "${ENVIRONMENT}" =~ ^(dev|stage|prod)$ ]]; then
  echo "ERROR: environment must be one of dev, stage, prod" >&2
  exit 1
fi

BACKEND_CONFIG="environments/${ENVIRONMENT}/backend.hcl"
VAR_FILE="environments/${ENVIRONMENT}/terraform.tfvars"

echo ">> terraform fmt -check -recursive"
terraform fmt -check -recursive

echo ">> terraform init -backend-config=${BACKEND_CONFIG}"
terraform init -reconfigure -backend-config="${BACKEND_CONFIG}"

echo ">> terraform validate"
terraform validate

echo ">> terraform plan -var-file=${VAR_FILE}"
terraform plan -var-file="${VAR_FILE}" -out="${ENVIRONMENT}.tfplan"

if [ "${AUTO_APPROVE_FLAG}" = "-auto-approve" ]; then
  echo ">> terraform apply ${ENVIRONMENT}.tfplan (auto-approved)"
  terraform apply "${ENVIRONMENT}.tfplan"
else
  read -r -p "Apply this plan to '${ENVIRONMENT}'? [y/N] " CONFIRM
  if [[ "${CONFIRM}" =~ ^[Yy]$ ]]; then
    terraform apply "${ENVIRONMENT}.tfplan"
  else
    echo "Aborted. Plan saved at ${ENVIRONMENT}.tfplan"
  fi
fi
