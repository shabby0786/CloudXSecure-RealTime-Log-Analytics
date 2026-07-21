# Backend config for the DEV environment.
# Usage: terraform init -backend-config=environments/dev/backend.hcl
#
# The bucket/table below must already exist. Create them first with:
#   scripts/bootstrap_backend.sh dev ap-south-1

bucket         = "cloudxsecure-tfstate-dev"
key            = "cloudxsecure/dev/terraform.tfstate"
region         = "ap-south-1"
dynamodb_table = "cloudxsecure-tfstate-lock-dev"
encrypt        = true
