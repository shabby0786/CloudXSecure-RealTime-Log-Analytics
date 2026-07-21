# ==============================================================================
# DynamoDB Module
# Stores processed log metrics written by the Lambda log processor.
# Partition key: log_source (e.g. service/app name)
# Sort key: event_time (ISO-8601 timestamp) - enables efficient time-range
# queries per source and natural chronological ordering.
# TTL enabled on `expires_at` for automatic cleanup of old metric rows.
# ==============================================================================

resource "aws_dynamodb_table" "metrics" {
  name         = "${var.name_prefix}-log-metrics"
  billing_mode = var.billing_mode
  hash_key     = "log_source"
  range_key    = "event_time"

  read_capacity  = var.billing_mode == "PROVISIONED" ? var.read_capacity : null
  write_capacity = var.billing_mode == "PROVISIONED" ? var.write_capacity : null

  attribute {
    name = "log_source"
    type = "S"
  }

  attribute {
    name = "event_time"
    type = "S"
  }

  attribute {
    name = "log_level"
    type = "S"
  }

  # GSI to query all metrics of a given severity (ERROR/WARN) across sources,
  # ordered by time - used by dashboards and alarms.
  global_secondary_index {
    name            = "log_level-event_time-index"
    hash_key        = "log_level"
    range_key       = "event_time"
    projection_type = "ALL"
    read_capacity   = var.billing_mode == "PROVISIONED" ? var.read_capacity : null
    write_capacity  = var.billing_mode == "PROVISIONED" ? var.write_capacity : null
  }

  ttl {
    attribute_name = "expires_at"
    enabled        = true
  }

  point_in_time_recovery {
    enabled = true
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = var.kms_key_arn
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-log-metrics"
  })

  lifecycle {
    prevent_destroy = false
  }
}
