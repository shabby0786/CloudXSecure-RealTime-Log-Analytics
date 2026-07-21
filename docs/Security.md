# Security

## Encryption

All persistent data stores are encrypted at rest with a single
customer-managed KMS key (`modules/kms`), with automatic annual key
rotation enabled by default:

| Resource | Encryption |
|---|---|
| S3 log archive bucket | SSE-KMS (bucket default), bucket keys enabled |
| DynamoDB metrics table | SSE-KMS |
| Kinesis Data Stream | Server-side encryption (KMS) |
| CloudWatch Log Group (Lambda) | KMS-encrypted |
| SNS alert topic | KMS-encrypted |

Data in transit uses TLS for all AWS API calls (enforced by the AWS
SDKs used inside the Lambda function and by AWS service endpoints).

## IAM — Least Privilege

The Lambda execution role (`modules/iam`) is composed of **one policy
per AWS service it touches**, each scoped to the specific resource(s)
it needs — not `*`:

- **CloudWatch policy** — `logs:CreateLogGroup/CreateLogStream/PutLogEvents`
  scoped to this project's log group ARN prefix only;
  `cloudwatch:PutMetricData` scoped via a `cloudwatch:namespace`
  condition to `CloudXSecure/LogAnalytics` only.
- **Kinesis policy** — read/consume actions scoped to the single
  stream ARN.
- **S3 policy** — `PutObject`/`PutObjectTagging` scoped to the
  `raw-logs/*` prefix of the single archive bucket only (no read,
  list, or delete permissions).
- **DynamoDB policy** — `PutItem`/`UpdateItem`/`BatchWriteItem`
  scoped to the single table (and its indexes) only.
- **SNS policy** — `Publish` scoped to the single alert topic ARN.
- **KMS policy** — `Decrypt`/`GenerateDataKey` scoped to the single
  project KMS key ARN.
- **VPC access** — the AWS-managed
  `AWSLambdaVPCAccessExecutionRole` policy, required for Lambda to
  create/manage ENIs in the private subnets.

No wildcard resource (`"*"`) is used except where the underlying AWS
API requires it (e.g. `cloudwatch:PutMetricData`, which does not
support resource-level ARNs — mitigated with a namespace condition).

## Network

- The Lambda function runs inside **private subnets** with **no
  inbound rules** on its security group — only outbound (egress)
  traffic is allowed, and only the Lambda needs to reach AWS service
  endpoints.
- **NAT Gateway(s)** provide outbound internet access for AWS API
  calls from the private subnets; there is no direct route from
  private subnets to the internet otherwise.
- Public subnets host only the NAT Gateway(s) — no compute resources
  are deployed there.
- A **VPC-endpoints security group** is included for teams that want
  to further reduce NAT dependency by adding interface endpoints for
  S3/DynamoDB/Kinesis/CloudWatch/SNS (see `modules/security_groups`);
  endpoints themselves aren't created by default to keep the base
  deployment simple and cost-predictable, but the SG is ready to
  attach to them.

## S3 Hardening

- Versioning enabled (protects against accidental overwrite/delete)
- All 4 public access block settings enabled
  (`BlockPublicAcls`, `BlockPublicPolicy`, `IgnorePublicAcls`,
  `RestrictPublicBuckets`)
- Server access logging enabled (bucket logs to itself under
  `access-logs/`)
- Lifecycle policy transitions `raw-logs/` objects to Glacier and
  expires them per `s3_noncurrent_version_expiration_days`, limiting the retention
  window of raw data

## DynamoDB Hardening

- Point-in-time recovery (PITR) enabled
- TTL enabled (`expires_at` attribute) so metric items age out
  automatically rather than growing the table indefinitely

## Secrets

No secrets are hardcoded anywhere in this repository. AWS credentials
must be supplied via the AWS CLI/SDK's standard credential chain
(environment variables, `~/.aws/credentials`, an assumed role, or an
OIDC-federated CI role) — never committed to source control. The
`.gitignore` excludes `terraform.tfvars` (except the per-environment
files, which intentionally contain no secrets) and all `.tfstate`
files, since Terraform state can contain sensitive values.

## Recommendations for Further Hardening

- Add VPC interface endpoints for S3/DynamoDB/Kinesis/CloudWatch/SNS
  to remove the NAT Gateway dependency entirely for AWS API traffic.
- Enable AWS Config + Security Hub for continuous compliance checks.
- Add a resource-based policy on the SNS topic and S3 bucket
  restricting access to the account/organization if this pipeline
  will ever be shared cross-account.
- Consider AWS WAF/Shield if a public-facing log ingestion API
  (API Gateway) is added in front of Kinesis in the future.
