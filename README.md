# CloudXSecure — Real-Time Log Analytics & Monitoring System

Production-ready, modular Terraform project that deploys a complete
real-time log analytics and monitoring pipeline on AWS: logs flow in
through **Kinesis**, get processed by **Lambda**, land as calculated
metrics in **DynamoDB** and as raw archives in **S3**, and are
visualized through **CloudWatch Dashboards/Alarms** with **SNS**
alerting on failures.

```
Producers → Kinesis Data Stream → Lambda (parse/filter/aggregate)
                                        │
              ┌─────────────────────────┼───────────────────────┐
              ▼                         ▼                        ▼
       DynamoDB (metrics)        S3 (raw log archive)     CloudWatch Metrics
                                                                   │
                                                                   ▼
                                                     CloudWatch Dashboard + Alarms
                                                                   │
                                                                   ▼
                                                              SNS → Email
```

See [docs/Architecture.md](docs/Architecture.md) for the full diagram
and design rationale.

## Repository Structure

```
CloudXSecure-RealTime-Log-Analytics/
│
├── README.md                # this file
├── LICENSE
├── .gitignore
├── versions.tf               # Terraform & provider version constraints
├── providers.tf               # AWS provider configuration
├── backend.tf                 # S3 + DynamoDB remote state backend
├── variables.tf                # root input variables
├── locals.tf                   # naming convention + common tags
├── main.tf                     # wires all modules together
├── outputs.tf                  # root outputs
├── terraform.tfvars.example    # example variable values
│
├── environments/
│   ├── dev/        backend.hcl + terraform.tfvars
│   ├── stage/       backend.hcl + terraform.tfvars
│   └── prod/         backend.hcl + terraform.tfvars
│
├── modules/
│   ├── vpc/                  # VPC, subnets, IGW, NAT, route tables
│   ├── security_groups/      # Lambda + VPC-endpoint security groups
│   ├── iam/                  # Lambda execution role + least-privilege policies
│   ├── kinesis/               # Kinesis Data Stream
│   ├── lambda/                 # Log processor Lambda + event source mapping
│   ├── s3/                     # Encrypted, versioned log archive bucket
│   ├── dynamodb/                # Metrics table
│   ├── cloudwatch/               # Dashboard + Alarms
│   ├── sns/                      # Alert topic + email subscription
│   ├── kms/                       # Customer-managed encryption key
│   └── quicksight/                 # Documentation-only placeholder module
│
├── lambda/
│   └── log_processor.py       # Python 3.12 log processing function
│
├── scripts/
│   ├── bootstrap_backend.sh    # one-time: create S3+DynamoDB backend infra
│   ├── deploy.sh                # fmt/init/validate/plan/apply wrapper
│   └── destroy.sh                # guarded destroy wrapper
│
├── docs/
│   ├── Architecture.md
│   ├── Deployment-Guide.md
│   ├── Cost-Estimation.md
│   └── Security.md
│
└── examples/                       # example event payloads, sample queries
```

## AWS Services Deployed

| Category | Services |
|---|---|
| Networking | VPC, 2 public + 2 private subnets, Internet Gateway, NAT Gateway(s), route tables |
| IAM | Lambda execution role with 6 scoped least-privilege policies |
| Streaming | Kinesis Data Stream (KMS-encrypted) |
| Compute | Lambda (Python 3.12), CloudWatch Log Group |
| Storage | S3 (versioned, SSE-KMS, lifecycle → Glacier) |
| Database | DynamoDB (on-demand, encrypted, PITR, TTL) |
| Monitoring | CloudWatch custom metrics, dashboard, 4 alarms |
| Notifications | SNS topic + optional email subscription |
| Security | KMS customer-managed key encrypting every data store |
| Analytics | QuickSight — documented manual setup (see docs) |

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.6
- AWS CLI v2, configured with credentials (`aws configure`)
- An AWS account with permissions to create the resources above

## Quick Start

```bash
# 1. Clone
git clone <this-repo-url>
cd CloudXSecure-RealTime-Log-Analytics

# 2. One-time: create the remote state bucket + lock table for an environment
./scripts/bootstrap_backend.sh dev ap-south-1

# 3. Init, plan, apply (interactive confirmation before apply)
./scripts/deploy.sh dev
```

Or run Terraform directly:

```bash
terraform init -backend-config=environments/dev/backend.hcl
terraform validate
terraform plan  -var-file=environments/dev/terraform.tfvars
terraform apply -var-file=environments/dev/terraform.tfvars
```

Full step-by-step instructions, including how to send a test log
record through the pipeline, are in
[docs/Deployment-Guide.md](docs/Deployment-Guide.md).

## Environments

Three environments are pre-configured under `environments/`: `dev`,
`stage`, and `prod`. Each has its own backend (isolated state file)
and its own `terraform.tfvars` (different CIDR ranges, NAT strategy,
shard counts, retention, and alarm thresholds — see
[docs/Deployment-Guide.md](docs/Deployment-Guide.md) for details).

## Terraform Commands Cheat Sheet

```bash
terraform fmt -recursive               # format all files
terraform validate                     # validate configuration
terraform plan  -var-file=environments/dev/terraform.tfvars
terraform apply -var-file=environments/dev/terraform.tfvars
terraform destroy -var-file=environments/dev/terraform.tfvars
terraform output                       # show all outputs
```

## Destroying an Environment

```bash
./scripts/destroy.sh dev
```

This requires typing the environment name again to confirm, and does
**not** delete the remote state bucket/lock table (delete those
manually if you're done with the environment entirely — see
[docs/Deployment-Guide.md](docs/Deployment-Guide.md#tearing-down-completely)).

## Documentation

- [Architecture](docs/Architecture.md) — diagram, data flow, design decisions
- [Deployment Guide](docs/Deployment-Guide.md) — full setup/teardown walkthrough
- [Security](docs/Security.md) — IAM, encryption, network posture
- [Cost Estimation](docs/Cost-Estimation.md) — approximate monthly cost by environment

## License

MIT — see [LICENSE](LICENSE).
