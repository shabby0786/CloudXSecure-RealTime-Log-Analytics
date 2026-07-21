#!/usr/bin/env bash
# =====================================================================
# bootstrap_backend.sh
# Creates the S3 bucket + DynamoDB table used for Terraform remote
# state (backend "s3") for a given environment. Run this ONCE per
# environment, BEFORE `terraform init`. This uses the AWS CLI directly
# (not Terraform) to avoid the chicken-and-egg problem of storing the
# backend's own state remotely.
#
# Usage:
#   ./scripts/bootstrap_backend.sh <environment> <aws-region>
#
# Example:
#   ./scripts/bootstrap_backend.sh dev ap-south-1
# =====================================================================

set -euo pipefail

ENVIRONMENT="${1:?Usage: $0 <environment: dev|stage|prod> <aws-region>}"
REGION="${2:?Usage: $0 <environment: dev|stage|prod> <aws-region>}"
PROJECT="cloudxsecure"

BUCKET="${PROJECT}-tfstate-${ENVIRONMENT}"
TABLE="${PROJECT}-tfstate-lock-${ENVIRONMENT}"

echo ">> Creating S3 bucket for state: ${BUCKET} in ${REGION}"
if aws s3api head-bucket --bucket "${BUCKET}" 2>/dev/null; then
  echo "   Bucket already exists, skipping creation."
else
  if [ "${REGION}" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "${BUCKET}" --region "${REGION}"
  else
    aws s3api create-bucket --bucket "${BUCKET}" --region "${REGION}" \
      --create-bucket-configuration LocationConstraint="${REGION}"
  fi
fi

echo ">> Enabling versioning on ${BUCKET}"
aws s3api put-bucket-versioning --bucket "${BUCKET}" \
  --versioning-configuration Status=Enabled

echo ">> Enabling default SSE (AES256) on ${BUCKET}"
aws s3api put-bucket-encryption --bucket "${BUCKET}" \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

echo ">> Blocking public access on ${BUCKET}"
aws s3api put-public-access-block --bucket "${BUCKET}" \
  --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

echo ">> Creating DynamoDB lock table: ${TABLE}"
if aws dynamodb describe-table --table-name "${TABLE}" --region "${REGION}" >/dev/null 2>&1; then
  echo "   Table already exists, skipping creation."
else
  aws dynamodb create-table \
    --table-name "${TABLE}" \
    --attribute-definitions AttributeName=LockID,AttributeType=S \
    --key-schema AttributeName=LockID,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    --region "${REGION}"

  echo ">> Waiting for table to become ACTIVE..."
  aws dynamodb wait table-exists --table-name "${TABLE}" --region "${REGION}"
fi

echo ""
echo "Backend bootstrap complete for environment '${ENVIRONMENT}'."
echo "Bucket:  ${BUCKET}"
echo "Table:   ${TABLE}"
echo ""
echo "Next: terraform init -backend-config=environments/${ENVIRONMENT}/backend.hcl"
