"""
CloudXSecure - Real-Time Log Analytics & Monitoring System
Lambda function: log_processor.py

Triggered by a Kinesis Data Stream event source mapping. For every
batch of records it:

  1. Decodes and parses each Kinesis record as JSON.
  2. Classifies records by severity (ERROR / WARN / INFO / other) and
     emits a compact log line per record so the CloudWatch Logs metric
     filters (see modules/cloudwatch) can count ERROR/WARN volume.
  3. Calculates simple real-time metrics (counts per severity, per
     log source).
  4. Writes aggregated metrics to DynamoDB.
  5. Archives the raw (parsed) log records to S3 under raw-logs/.
  6. Publishes custom CloudWatch metrics (namespace: CloudXSecure/LogAnalytics).
  7. Publishes an SNS notification if the batch fails to process, or if
     the ERROR rate within a single batch crosses a threshold (a fast,
     per-batch signal that complements the CloudWatch metric-filter
     alarm, which looks at sustained volume over time).

DynamoDB table schema (see modules/dynamodb):
  hash_key (partition key): log_source  (S)
  range_key (sort key):     event_time  (S, ISO-8601, sortable as text)
  GSI "log_level-event_time-index": hash_key log_level (S), range_key event_time (S)

IAM permissions granted to this function's role (see modules/iam) are
PutItem / UpdateItem / GetItem / Query on DynamoDB -- NOT BatchWriteItem
-- so metrics are written with individual put_item calls rather than
a batch writer.

Environment variables (set by Terraform):
  DYNAMODB_TABLE                     - DynamoDB table name for metrics
  S3_BUCKET                          - S3 bucket name for raw log archival
  SNS_TOPIC_ARN                      - SNS topic ARN for failure/threshold alerts
  ENVIRONMENT                        - deployment environment (dev/stage/prod)
  BATCH_ERROR_RATE_ALERT_THRESHOLD   - fraction (0-1) of ERROR logs in a
                                       single batch that triggers an SNS
                                       alert (default 0.5)
"""

import base64
import json
import logging
import os
import time
import uuid
from collections import Counter
from datetime import datetime, timezone
from decimal import Decimal

import boto3
from botocore.exceptions import ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)

dynamodb = boto3.resource("dynamodb")
s3 = boto3.client("s3")
cloudwatch = boto3.client("cloudwatch")
sns = boto3.client("sns")

DYNAMODB_TABLE = os.environ["DYNAMODB_TABLE"]
S3_BUCKET = os.environ["S3_BUCKET"]
SNS_TOPIC_ARN = os.environ["SNS_TOPIC_ARN"]
ENVIRONMENT = os.environ.get("ENVIRONMENT", "dev")
BATCH_ERROR_RATE_ALERT_THRESHOLD = float(os.environ.get("BATCH_ERROR_RATE_ALERT_THRESHOLD", "0.5"))
METRICS_NAMESPACE = "CloudXSecure/LogAnalytics"
SEVERITY_LEVELS = ("ERROR", "WARN", "INFO", "DEBUG")
METRICS_TTL_SECONDS = 90 * 24 * 60 * 60  # 90 days

table = dynamodb.Table(DYNAMODB_TABLE)


def lambda_handler(event, context):
    """Entry point invoked by the Kinesis event source mapping."""
    records = event.get("Records", [])
    logger.info(json.dumps({"msg": "batch_received", "record_count": len(records)}, separators=(",", ":")))

    parsed_logs = []
    failed_count = 0

    for record in records:
        try:
            payload = _decode_record(record)
            parsed_logs.append(payload)
            # Emit a compact log line per record so the CloudWatch Logs
            # metric filters (pattern: "level":"ERROR" / "level":"WARN")
            # can count severity volume over time.
            logger.info(json.dumps({
                "level": payload["level"],
                "log_source": payload["log_source"],
                "event_time": payload["event_time"],
            }, separators=(",", ":")))
        except Exception:
            failed_count += 1
            logger.exception("Failed to decode/parse Kinesis record %s",
                              record.get("kinesis", {}).get("sequenceNumber"))

    if not parsed_logs:
        logger.warning("No valid log records in this batch (failed=%d)", failed_count)
        if failed_count:
            _publish_alert(
                subject=f"[{ENVIRONMENT}] CloudXSecure: batch had 0 valid records",
                message=f"{failed_count} record(s) failed to parse in this Kinesis batch.",
            )
        return _response(0, failed_count)

    try:
        metrics = _calculate_metrics(parsed_logs)
        _write_metrics_to_dynamodb(metrics)
        _archive_raw_logs_to_s3(parsed_logs)
        _publish_cloudwatch_metrics(metrics)
        _maybe_alert_on_error_rate(metrics)
    except Exception as exc:
        logger.exception("Unhandled error while processing batch")
        _publish_alert(
            subject=f"[{ENVIRONMENT}] CloudXSecure: Lambda processing failure",
            message=f"log_processor failed while handling a batch of "
                     f"{len(parsed_logs)} record(s): {exc}",
        )
        raise

    return _response(len(parsed_logs), failed_count)


def _decode_record(record):
    """Base64-decode a Kinesis record and parse it as JSON.

    Expected (flexible) log shape:
        {
          "log_group": "app/api",             # -> mapped to log_source
          "level": "ERROR" | "WARN" | "INFO" | "DEBUG",
          "message": "...",
          "timestamp": "2026-07-20T10:00:00Z"   (optional; defaults to now)
        }
    """
    raw_bytes = base64.b64decode(record["kinesis"]["data"])
    data = json.loads(raw_bytes.decode("utf-8"))

    level = str(data.get("level", data.get("severity", "INFO"))).upper()
    if level not in SEVERITY_LEVELS:
        level = "INFO"

    ts = data.get("timestamp")
    if ts:
        try:
            event_dt = datetime.fromisoformat(ts.replace("Z", "+00:00")).astimezone(timezone.utc)
        except ValueError:
            event_dt = datetime.now(timezone.utc)
    else:
        event_dt = datetime.now(timezone.utc)

    # ISO-8601 with milliseconds, always UTC ("Z") -- sorts correctly as
    # a plain string, which is what the DynamoDB range key requires.
    event_time = event_dt.strftime("%Y-%m-%dT%H:%M:%S.%f")[:-3] + "Z"

    log_source = data.get("log_group", data.get("log_source", "unknown"))

    return {
        "log_source": log_source,
        "level": level,
        "message": data.get("message", ""),
        "event_time": event_time,
        "source_component": data.get("source", "unknown"),
        "raw": data,
    }


def _calculate_metrics(parsed_logs):
    """Aggregate counts per log_source and per severity for this batch."""
    per_source_severity = Counter()
    per_severity_total = Counter()

    for log in parsed_logs:
        per_source_severity[(log["log_source"], log["level"])] += 1
        per_severity_total[log["level"]] += 1

    return {
        "per_source_severity": per_source_severity,
        "per_severity_total": per_severity_total,
        "total_records": len(parsed_logs),
        "batch_event_time": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%f")[:-3] + "Z",
    }


def _write_metrics_to_dynamodb(metrics):
    """Write one aggregated metric item per (log_source, severity) pair.

    Uses individual put_item calls (not a batch writer) because the
    Lambda's IAM role is only granted PutItem/UpdateItem/GetItem/Query,
    not BatchWriteItem.
    """
    ttl_value = int(time.time()) + METRICS_TTL_SECONDS
    written = 0

    for (log_source, severity), count in metrics["per_source_severity"].items():
        table.put_item(
            Item={
                "log_source": log_source,
                "event_time": metrics["batch_event_time"],
                "log_level": severity,
                "count": Decimal(count),
                "environment": ENVIRONMENT,
                "expires_at": ttl_value,
            }
        )
        written += 1

    logger.info(json.dumps({"msg": "dynamodb_write_complete", "items_written": written}, separators=(",", ":")))


def _archive_raw_logs_to_s3(parsed_logs):
    """Archive the raw parsed logs for this batch as a single NDJSON object."""
    now = datetime.now(timezone.utc)
    key = (
        f"raw-logs/{now.strftime('%Y/%m/%d/%H')}/"
        f"{now.strftime('%Y%m%dT%H%M%S')}-{uuid.uuid4().hex}.jsonl"
    )
    body = "\n".join(json.dumps(log["raw"]) for log in parsed_logs)

    s3.put_object(
        Bucket=S3_BUCKET,
        Key=key,
        Body=body.encode("utf-8"),
        ContentType="application/x-ndjson",
        ServerSideEncryption="aws:kms",
    )
    logger.info(json.dumps({"msg": "s3_archive_complete", "records": len(parsed_logs), "key": key}, separators=(",", ":")))


def _publish_cloudwatch_metrics(metrics):
    """Publish custom metrics: RecordsProcessed and per-severity counts."""
    metric_data = [
        {
            "MetricName": "RecordsProcessed",
            "Dimensions": [{"Name": "Environment", "Value": ENVIRONMENT}],
            "Value": metrics["total_records"],
            "Unit": "Count",
        }
    ]

    for severity, count in metrics["per_severity_total"].items():
        metric_data.append(
            {
                "MetricName": "LogsBySeverity",
                "Dimensions": [
                    {"Name": "Environment", "Value": ENVIRONMENT},
                    {"Name": "Severity", "Value": severity},
                ],
                "Value": count,
                "Unit": "Count",
            }
        )

    # CloudWatch recommends batching in chunks of 20 metric data points.
    for i in range(0, len(metric_data), 20):
        cloudwatch.put_metric_data(
            Namespace=METRICS_NAMESPACE,
            MetricData=metric_data[i:i + 20],
        )
    logger.info(json.dumps({"msg": "cloudwatch_metrics_published", "count": len(metric_data)}, separators=(",", ":")))


def _maybe_alert_on_error_rate(metrics):
    """Publish an SNS alert if the ERROR rate in this batch is too high."""
    total = metrics["total_records"]
    error_count = metrics["per_severity_total"].get("ERROR", 0)
    if total == 0:
        return

    error_rate = error_count / total
    if error_rate >= BATCH_ERROR_RATE_ALERT_THRESHOLD:
        _publish_alert(
            subject=f"[{ENVIRONMENT}] CloudXSecure: high ERROR rate detected",
            message=(
                f"ERROR rate in the last batch was {error_rate:.0%} "
                f"({error_count}/{total} records), which is at or above the "
                f"configured threshold of {BATCH_ERROR_RATE_ALERT_THRESHOLD:.0%}."
            ),
        )


def _publish_alert(subject, message):
    try:
        sns.publish(
            TopicArn=SNS_TOPIC_ARN,
            Subject=subject[:100],
            Message=message,
        )
    except ClientError:
        logger.exception("Failed to publish SNS alert")


def _response(processed, failed):
    return {
        "statusCode": 200,
        "processed": processed,
        "failed": failed,
    }
