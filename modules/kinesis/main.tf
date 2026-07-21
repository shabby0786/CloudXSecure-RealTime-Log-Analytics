# ==============================================================================
# Kinesis Module
# Real-time log ingestion stream, encrypted at rest with the shared KMS key.
# ==============================================================================

resource "aws_kinesis_stream" "logs" {
  name             = "${var.name_prefix}-log-stream"
  shard_count      = var.shard_count
  retention_period = var.retention_hours

  encryption_type = "KMS"
  kms_key_id      = var.kms_key_arn

  shard_level_metrics = [
    "IncomingBytes",
    "IncomingRecords",
    "OutgoingBytes",
    "OutgoingRecords",
    "WriteProvisionedThroughputExceeded",
    "ReadProvisionedThroughputExceeded",
    "IteratorAgeMilliseconds",
  ]

  stream_mode_details {
    stream_mode = "PROVISIONED"
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-log-stream"
  })
}
