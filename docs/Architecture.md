# Architecture

## Overview

CloudXSecure is a real-time log analytics pipeline. Applications (or
a log shipper/agent) put JSON log records onto a Kinesis Data Stream.
A Lambda function consumes the stream, parses each record, classifies
it by severity, calculates rolling metrics, writes those metrics to
DynamoDB, archives the raw records to S3, emits custom CloudWatch
metrics, and raises SNS alerts on failures or elevated error rates.

## Diagram

```
                         ┌─────────────────────────────────────────────┐
                         │                    VPC                      │
                         │                                              │
  Log Producers          │   ┌───────────────┐      ┌───────────────┐  │
  (apps, agents,   ───────────▶  Kinesis Data  │──────▶│  Lambda        │  │
   services)         │   │   │   Stream       │      │  log_processor │  │
                         │   └───────────────┘      │  (private      │  │
                         │                            │   subnets)     │  │
                         │                            └───────┬───────┘  │
                         │                                     │          │
                         │            ┌────────────────────────┼───────┐  │
                         │            ▼                        ▼       │  │
                         │   ┌─────────────────┐      ┌───────────────┐│  │
                         │   │   DynamoDB       │      │  S3 bucket    ││  │
                         │   │   (metrics)      │      │  (raw archive)││  │
                         │   └─────────────────┘      └───────────────┘│  │
                         │                                              │
                         │   NAT Gateway(s) in public subnets provide   │
                         │   outbound internet for AWS API calls        │
                         └─────────────────────────────────────────────┘
                                          │
                                          ▼
                          ┌───────────────────────────────┐
                          │  CloudWatch custom metrics      │
                          │  (namespace: CloudXSecure/       │
                          │   LogAnalytics)                   │
                          └───────────────┬───────────────────┘
                                            │
                          ┌─────────────────▼─────────────────┐
                          │   CloudWatch Dashboard + Alarms     │
                          └─────────────────┬─────────────────┘
                                            │  (alarm state change / Lambda failure)
                                            ▼
                                      SNS Topic → Email

   All of Kinesis, S3, DynamoDB, CloudWatch Logs and SNS are encrypted
   with a single customer-managed KMS key.

   (Optional, manual) QuickSight can be pointed at the S3 archive via
   Athena/Glue, or at DynamoDB via a custom data connector, to build
   executive dashboards. See Deployment-Guide.md.
```

## Data Flow

1. **Ingest** — Producers write JSON log records to the Kinesis Data
   Stream (`{project}-{env}-log-stream`).
2. **Process** — A Lambda event source mapping pulls batches
   (default 100 records / 5s window) from Kinesis and invokes
   `log_processor.lambda_handler`.
3. **Parse & Filter** — Each record is base64-decoded, JSON-parsed,
   and classified by `level`/`severity` into `ERROR`, `WARN`, `INFO`,
   or `DEBUG`.
4. **Aggregate** — Per-batch counts are calculated per
   `(log_group, severity)` pair.
5. **Persist metrics** — Aggregated counts are written to DynamoDB
   (`{project}-{env}-log-metrics`), partitioned by `log_group` with a
   `timestamp` sort key, a GSI on `severity`, and a 90-day TTL.
6. **Archive raw logs** — The full batch is written as newline-delimited
   JSON to S3 under `raw-logs/YYYY/MM/DD/HH/…jsonl`, which then
   transitions to Glacier per the lifecycle policy.
7. **Emit metrics** — `RecordsProcessed` and `LogsBySeverity` custom
   metrics are published to CloudWatch under the
   `CloudXSecure/LogAnalytics` namespace.
8. **Alert** — If the batch's ERROR rate crosses
   `ERROR_RATE_ALARM_THRESHOLD`, or if processing itself throws, an
   SNS notification is published. CloudWatch Alarms independently
   watch Lambda errors/throttles, Kinesis consumer lag, and DynamoDB
   throttling, and also notify the same SNS topic.

## Design Decisions

- **Single KMS key** for all data stores — simplifies key policy
  management and auditing while still giving full control over
  rotation and access, appropriate for a single-application pipeline.
- **Lambda inside private subnets** — no inbound access is needed;
  egress-only security group + NAT Gateway gives the function outbound
  access to AWS APIs while keeping it off the public internet.
- **DynamoDB on-demand billing by default** — unpredictable, bursty
  log traffic doesn't fit a fixed provisioned-capacity model well;
  `PROVISIONED` mode remains available via `dynamodb_billing_mode` for
  cost-predictable, high-and-steady workloads.
- **Single NAT Gateway in dev/stage, one per AZ in prod** — controlled
  via `single_nat_gateway`, trading cost for availability per
  environment.
- **QuickSight left as documentation** — Terraform's AWS provider
  support for QuickSight datasets/analyses is limited and QuickSight
  requires an interactive account sign-up step, so it's intentionally
  out of scope for `terraform apply` and instead documented as a
  manual follow-on step.
