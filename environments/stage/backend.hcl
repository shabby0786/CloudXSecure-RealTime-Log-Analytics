# Backend config for the STAGE environment.
# Usage: terraform init -backend-config=environments/stage/backend.hcl
#
# The bucket/table below must already exist. Create them first with:
#   scripts/bootstrap_backend.sh stage ap-south-1

bucket         = "cloudxsecure-tfstate-stage"
key            = "cloudxsecure/stage/terraform.tfstate"
region         = "ap-south-1"
dynamodb_table = "cloudxsecure-tfstate-lock-stage"
encrypt        = true
