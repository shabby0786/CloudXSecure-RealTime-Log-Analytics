# ==============================================================================
# Remote State Backend (S3 + DynamoDB Locking)
# ==============================================================================
# NOTE: Backend configuration blocks cannot use variables/interpolation.
# 1. Create the S3 bucket + DynamoDB table first (see scripts/deploy.sh or
#    docs/Deployment-Guide.md for a one-time bootstrap snippet).
# 2. Fill in the values below (or pass via `-backend-config` at init time).
# 3. Each environment (environments/<env>) has its own backend.tf that sets
#    a unique `key` so state files don't collide between dev/stage/prod.
#
# Example bootstrap commands (run once, outside Terraform, before first init):
#
#   aws s3api create-bucket \
#     --bucket cloudxsecure-tfstate-<unique-suffix> \
#     --region ap-south-1 \
#     --create-bucket-configuration LocationConstraint=ap-south-1
#
#   aws s3api put-bucket-versioning \
#     --bucket cloudxsecure-tfstate-<unique-suffix> \
#     --versioning-configuration Status=Enabled
#
#   aws s3api put-bucket-encryption \
#     --bucket cloudxsecure-tfstate-<unique-suffix> \
#     --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
#
#   aws dynamodb create-table \
#     --table-name cloudxsecure-tfstate-lock \
#     --attribute-definitions AttributeName=LockID,AttributeType=S \
#     --key-schema AttributeName=LockID,KeyType=HASH \
#     --billing-mode PAY_PER_REQUEST
#
# This root backend.tf is intentionally left as a local backend so the root
# module can also be used standalone/for quick testing. For real deployments,
# use the per-environment backend.tf files under environments/<env>/backend.tf.
# ==============================================================================

terraform {
  backend "local" {
    path = "terraform.tfstate"
  }
}
