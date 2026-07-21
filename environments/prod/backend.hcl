# Backend config for the PROD environment.
# Usage: terraform init -backend-config=environments/prod/backend.hcl
#
# The bucket/table below must already exist. Create them first with:
#   scripts/bootstrap_backend.sh prod ap-south-1

bucket         = "cloudxsecure-tfstate-prod"
key            = "cloudxsecure/prod/terraform.tfstate"
region         = "ap-south-1"
dynamodb_table = "cloudxsecure-tfstate-lock-prod"
encrypt        = true
