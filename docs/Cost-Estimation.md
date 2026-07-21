# Cost Estimation

> Approximate, US/AP-South region pricing as a rough guide only —
> always confirm current pricing with the
> [AWS Pricing Calculator](https://calculator.aws) for your account,
> region, and actual traffic volume. Prices below assume light/medium
> steady traffic, not burst/peak.

## Fixed Monthly Costs (regardless of traffic)

| Resource | Dev / Stage (1 NAT) | Prod (1 NAT per AZ = 2) |
|---|---|---|
| NAT Gateway(s) — hourly charge | ~$32/mo (1 × $0.045/hr) | ~$65/mo (2 × $0.045/hr) |
| Kinesis shard(s) — hourly charge | ~$11/mo (1 shard × $0.015/hr) | ~$43/mo (4 shards) |
| KMS customer-managed key | $1/mo | $1/mo |
| CloudWatch Dashboard | $3/mo (first 3 free, then $3 each) | $3/mo |
| DynamoDB (on-demand, idle) | ~$0 base | ~$0 base |
| S3 (idle) | ~$0 base | ~$0 base |
| **Subtotal (fixed)** | **~$47/mo** | **~$112/mo** |

## Variable Costs (scale with traffic)

| Resource | Unit Cost (approx.) | Notes |
|---|---|---|
| Kinesis PUT payload units | $0.014 per million | 1 unit per 25KB |
| Lambda requests | $0.20 per million | + duration cost below |
| Lambda duration | $0.0000166667 per GB-second | 256MB × ~200ms avg ≈ negligible per invocation |
| NAT Gateway data processing | $0.045 per GB | Applies to Lambda's outbound AWS API calls |
| DynamoDB on-demand writes | $1.25 per million WRU | Metrics writes only, not raw logs |
| S3 PUT requests | $0.005 per 1,000 requests | One PUT per Lambda batch (not per log line) |
| S3 Standard storage | $0.023 per GB/mo | Before Glacier transition |
| S3 Glacier storage | $0.004 per GB/mo | After lifecycle transition (default: 90 days) |
| CloudWatch custom metrics | $0.30 per metric/mo | `RecordsProcessed` + `LogsBySeverity` per severity value (~5 metrics total) |
| SNS email notifications | $2 per 100,000 | Alerts only, typically very low volume |

## Example: 10 million log records/month, ~500 bytes each

| Item | Estimate |
|---|---|
| Kinesis PUT units (10M ÷ 25KB-equivalent, ~1 unit/record) | ~$0.14 |
| Lambda invocations (batches of 100 → ~100,000 invocations) | ~$0.02 + duration (~$1–3) |
| DynamoDB writes (aggregated, much less than 10M) | < $1 |
| S3 storage (5GB/mo raw, mostly moves to Glacier) | ~$0.15 Standard + ~$0.02 Glacier |
| NAT data processing (Lambda ↔ AWS APIs, small payloads) | ~$1–3 |
| CloudWatch custom metrics (~5 metrics) | ~$1.50 |
| **Variable total** | **~$5–10/mo** |

## Estimated All-In Monthly Cost

| Environment | Fixed | Variable (moderate traffic) | **Total (approx.)** |
|---|---|---|---|
| Dev | ~$47 | ~$2–5 | **~$50–55/mo** |
| Stage | ~$47 (2 shards ≈ +$11) | ~$5–10 | **~$65–70/mo** |
| Prod | ~$112 | ~$10–30+ (scales with real traffic) | **~$125–150+/mo** |

## Cost Optimization Levers Already Built In

- `single_nat_gateway = true` in dev/stage avoids paying for a NAT
  Gateway per AZ — only `prod` pays for HA NAT.
- `dynamodb_billing_mode = "PAY_PER_REQUEST"` avoids paying for idle
  provisioned capacity; switch to `"PROVISIONED"` with
  `dynamodb_read_capacity`/`dynamodb_write_capacity` once traffic is
  steady enough to make reserved capacity cheaper.
- S3 lifecycle policy (`s3_glacier_transition_days`) moves cold data
  to Glacier automatically instead of leaving it in S3 Standard.
- `kinesis_shard_count` and `kinesis_retention_hours` are both
  variables — right-size per environment rather than over-provisioning.
- CloudWatch log retention (`log_retention_days`) prevents logs
  from accumulating indefinitely (default 7/14/30 days across
  dev/stage/prod).

## What's NOT Included Above

- Data transfer OUT to the internet (this pipeline has none by
  design — all data stays within AWS services)
- AWS Support plan costs
- QuickSight (manual, separate per-user/session pricing — see AWS
  QuickSight pricing page, not covered by this Terraform project)
- One-time engineering time to set up/validate the pipeline
