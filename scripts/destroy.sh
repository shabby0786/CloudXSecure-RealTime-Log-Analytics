#!/usr/bin/env bash
# =====================================================================
# destroy.sh
# Convenience wrapper to destroy all resources for a given environment.
#
# Usage:
#   ./scripts/destroy.sh <environment>
#
# Example:
#   ./scripts/destroy.sh dev
# =====================================================================

set -euo pipefail

ENVIRONMENT="${1:?Usage: $0 <environment: dev|stage|prod>}"

if [[ ! "${ENVIRONMENT}" =~ ^(dev|stage|prod)$ ]]; then
  echo "ERROR: environment must be one of dev, stage, prod" >&2
  exit 1
fi

BACKEND_CONFIG="environments/${ENVIRONMENT}/backend.hcl"
VAR_FILE="environments/${ENVIRONMENT}/terraform.tfvars"

echo "!! You are about to DESTROY all resources in environment: ${ENVIRONMENT}"
read -r -p "Type the environment name again to confirm: " CONFIRM
if [ "${CONFIRM}" != "${ENVIRONMENT}" ]; then
  echo "Confirmation did not match. Aborting."
  exit 1
fi

terraform init -reconfigure -backend-config="${BACKEND_CONFIG}"
terraform destroy -var-file="${VAR_FILE}"

echo ""
echo "Destroy complete for '${ENVIRONMENT}'."
echo "NOTE: the S3 state bucket and DynamoDB lock table created by"
echo "bootstrap_backend.sh are NOT deleted by this script. Remove them"
echo "manually if you no longer need this environment at all."
