# Deployment Guide

## 1. Prerequisites

- Terraform >= 1.6 installed (`terraform version`)
- AWS CLI v2 installed and configured (`aws sts get-caller-identity`
  should return your account)
- IAM permissions to create VPC, IAM, Lambda, Kinesis, S3, DynamoDB,
  CloudWatch, SNS, and KMS resources
- Python 3.12 not required locally — Terraform packages the Lambda
  zip for you via the `archive` provider

## 2. Choose an Environment

This repo ships three pre-configured environments:

| Environment | Purpose | NAT strategy | Kinesis shards |
|---|---|---|---|
| `dev` | Development / testing | Single shared NAT (cheap) | 1 |
| `stage` | Pre-production validation | Single shared NAT | 2 |
| `prod` | Production | One NAT per AZ (HA) | 4 |

Each environment has its own state file (isolated blast radius) and
its own `terraform.tfvars` under `environments/<env>/`.

## 3. Bootstrap the Remote State Backend (one-time, per environment)

Terraform's S3 backend needs a bucket (state storage) and a DynamoDB
table (state locking) to already exist before `terraform init` can
use them. Create them with the provided script:

```bash
./scripts/bootstrap_backend.sh dev ap-south-1
```

This creates:
- S3 bucket `cloudxsecure-tfstate-dev` (versioned, SSE-AES256, public
  access blocked)
- DynamoDB table `cloudxsecure-tfstate-lock-dev` (pay-per-request)

Repeat for `stage`/`prod` as needed, adjusting the region if desired.
**Bucket names must be globally unique** — if `cloudxsecure-tfstate-dev`
is already taken, edit the bucket name in both
`scripts/bootstrap_backend.sh` and `environments/dev/backend.hcl`
before running it.

## 4. Init, Plan, Apply

### Option A — using the wrapper script

```bash
./scripts/deploy.sh dev
```

This runs `terraform fmt -check`, `init`, `validate`, `plan`, prompts
for confirmation, then `apply`. Pass `-auto-approve` as a second
argument to skip the confirmation prompt (useful in CI):

```bash
./scripts/deploy.sh prod -auto-approve
```

### Option B — running Terraform directly

```bash
terraform init -backend-config=environments/dev/backend.hcl
terraform validate
terraform plan  -var-file=environments/dev/terraform.tfvars
terraform apply -var-file=environments/dev/terraform.tfvars
```

Switching environments in the same working directory requires
re-initializing against the new backend:

```bash
terraform init -reconfigure -backend-config=environments/stage/backend.hcl
```

## 5. Confirm the SNS Email Subscription

If you listed any addresses in `alarm_email_subscriptions` in your
`terraform.tfvars`, AWS sends a confirmation email to each address
after `apply`. You must click the confirmation link — otherwise no
alerts will be delivered to that address.

## 6. Send a Test Log Record

Once applied, get the Kinesis stream name from the outputs:

```bash
terraform output kinesis_stream_name
```

Send a test record with the AWS CLI:

```bash
aws kinesis put-record \
  --stream-name "$(terraform output -raw kinesis_stream_name)" \
  --partition-key "test-1" \
  --data '{"log_group":"app/api","level":"ERROR","message":"Test error from deployment guide","timestamp":"2026-07-20T10:00:00Z"}' \
  --region ap-south-1
```

Within a few seconds you should see:
- A new item in DynamoDB: `aws dynamodb scan --table-name $(terraform output -raw dynamodb_table_name)`
- A new object in S3 under `raw-logs/`
- A `RecordsProcessed` / `LogsBySeverity` data point on the
  CloudWatch dashboard
- If `level` was `ERROR` and it was the only record in the batch, an
  SNS alert (100% error rate ≥ default 50% threshold)

## 7. View the Dashboard

```bash
terraform output cloudwatch_dashboard_name
```

Open the AWS Console → CloudWatch → Dashboards → the name above.

## 8. (Optional, Manual) Connect QuickSight

Terraform does not provision QuickSight (see
[Architecture.md](Architecture.md#design-decisions)). To visualize
data manually:

**From the S3 archive:**
1. Enable QuickSight in your account/region (one-time, console only).
2. Create a Glue Crawler (or manual Glue table) over the S3 bucket's
   `raw-logs/` prefix, using JSON classification.
3. In QuickSight, create a new dataset using Athena, pointing at the
   Glue database/table.
4. Build an analysis/dashboard on top of it.

**From DynamoDB metrics:**
1. QuickSight cannot query DynamoDB directly. Either export
   DynamoDB → S3 (via a scheduled export or Lambda) and follow the S3
   steps above, or front DynamoDB with a small Athena federated query
   connector.

Use the suggested names from `terraform output` (module `quicksight`
also exposes `suggested_analysis_name` / `suggested_dashboard_name`
for consistency, visible via `terraform state show module.quicksight`).

## Tearing Down Completely

```bash
./scripts/destroy.sh dev
```

Then, if you no longer need the environment at all, manually remove
the bootstrap backend infrastructure (this is intentionally NOT
automated, to avoid accidentally deleting state):

```bash
aws s3 rb s3://cloudxsecure-tfstate-dev --force
aws dynamodb delete-table --table-name cloudxsecure-tfstate-lock-dev --region ap-south-1
```

## Troubleshooting

| Symptom | Likely Cause | Fix |
|---|---|---|
| `BucketAlreadyExists` during bootstrap | S3 bucket names are global | Pick a unique bucket name in `backend.hcl` and `bootstrap_backend.sh` |
| `terraform init` fails with backend errors | Backend not bootstrapped, or wrong region | Re-run `bootstrap_backend.sh`, check `backend.hcl` region |
| Lambda never fires | No records sent, or event source mapping disabled | `aws lambda list-event-source-mappings --function-name <name>` |
| SNS alert never arrives | Email subscription not confirmed | Check inbox/spam for the AWS confirmation email |
| `terraform plan` shows unexpected NAT changes | Switched `single_nat_gateway` value | Expected — this changes NAT topology intentionally |
