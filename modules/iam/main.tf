# ==============================================================================
# IAM Module
# Lambda execution role with least-privilege, resource-scoped policies.
# Split into separate policy documents/attachments (per the requirement list)
# rather than one monolithic policy, so each concern can be audited or
# revoked independently.
# ==============================================================================

# ------------------------------------------------------------------------------
# Trust policy - only the Lambda service can assume this role.
# ------------------------------------------------------------------------------
data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_execution" {
  name               = "${var.name_prefix}-lambda-execution-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-lambda-execution-role"
  })
}

# ------------------------------------------------------------------------------
# CloudWatch Logs policy - scoped to this function's log group only.
# ------------------------------------------------------------------------------
data "aws_iam_policy_document" "cloudwatch_logs" {
  statement {
    sid    = "WriteToOwnLogGroup"
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = [
      "${var.log_group_arn}:*",
    ]
  }
}

resource "aws_iam_policy" "cloudwatch_logs" {
  name        = "${var.name_prefix}-lambda-cloudwatch-policy"
  description = "Allows the log processor Lambda to write to its own CloudWatch Log Group."
  policy      = data.aws_iam_policy_document.cloudwatch_logs.json
}

# ------------------------------------------------------------------------------
# Kinesis policy - read-only access to the ingestion stream (event source
# mapping requires these actions on the stream and its shards).
# ------------------------------------------------------------------------------
data "aws_iam_policy_document" "kinesis" {
  statement {
    sid    = "ConsumeFromLogStream"
    effect = "Allow"
    actions = [
      "kinesis:GetRecords",
      "kinesis:GetShardIterator",
      "kinesis:DescribeStream",
      "kinesis:DescribeStreamSummary",
      "kinesis:ListShards",
      "kinesis:ListStreams",
      "kinesis:SubscribeToShard",
    ]
    resources = [var.kinesis_stream_arn]
  }
}

resource "aws_iam_policy" "kinesis" {
  name        = "${var.name_prefix}-lambda-kinesis-policy"
  description = "Allows the log processor Lambda to consume records from the Kinesis log stream."
  policy      = data.aws_iam_policy_document.kinesis.json
}

# ------------------------------------------------------------------------------
# S3 policy - write-only access to archive raw logs into this bucket.
# ------------------------------------------------------------------------------
data "aws_iam_policy_document" "s3" {
  statement {
    sid    = "ArchiveRawLogs"
    effect = "Allow"
    actions = [
      "s3:PutObject",
      "s3:GetObject",
    ]
    resources = ["${var.s3_bucket_arn}/raw-logs/*"]
  }

  statement {
    sid       = "ListBucketForArchive"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [var.s3_bucket_arn]
    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["raw-logs/*"]
    }
  }
}

resource "aws_iam_policy" "s3" {
  name        = "${var.name_prefix}-lambda-s3-policy"
  description = "Allows the log processor Lambda to archive raw logs into the S3 bucket's raw-logs/ prefix."
  policy      = data.aws_iam_policy_document.s3.json
}

# ------------------------------------------------------------------------------
# DynamoDB policy - write processed metrics; scoped to the table and its GSIs.
# ------------------------------------------------------------------------------
data "aws_iam_policy_document" "dynamodb" {
  statement {
    sid    = "WriteMetrics"
    effect = "Allow"
    actions = [
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
      "dynamodb:GetItem",
      "dynamodb:Query",
    ]
    resources = [
      var.dynamodb_table_arn,
      "${var.dynamodb_table_arn}/index/*",
    ]
  }
}

resource "aws_iam_policy" "dynamodb" {
  name        = "${var.name_prefix}-lambda-dynamodb-policy"
  description = "Allows the log processor Lambda to write processed metrics to DynamoDB."
  policy      = data.aws_iam_policy_document.dynamodb.json
}

# ------------------------------------------------------------------------------
# SNS policy - publish failure notifications only.
# ------------------------------------------------------------------------------
data "aws_iam_policy_document" "sns" {
  statement {
    sid       = "PublishFailureAlerts"
    effect    = "Allow"
    actions   = ["sns:Publish"]
    resources = [var.sns_topic_arn]
  }
}

resource "aws_iam_policy" "sns" {
  name        = "${var.name_prefix}-lambda-sns-policy"
  description = "Allows the log processor Lambda to publish failure notifications to SNS."
  policy      = data.aws_iam_policy_document.sns.json
}

# ------------------------------------------------------------------------------
# KMS policy - use (not manage) the shared CMK for encrypt/decrypt operations
# performed as part of writing to S3/DynamoDB and reading from Kinesis.
# ------------------------------------------------------------------------------
data "aws_iam_policy_document" "kms" {
  statement {
    sid    = "UseSharedCMK"
    effect = "Allow"
    actions = [
      "kms:Decrypt",
      "kms:GenerateDataKey",
      "kms:DescribeKey",
    ]
    resources = [var.kms_key_arn]
  }
}

resource "aws_iam_policy" "kms" {
  name        = "${var.name_prefix}-lambda-kms-policy"
  description = "Allows the log processor Lambda to use the shared KMS key for encryption/decryption."
  policy      = data.aws_iam_policy_document.kms.json
}

# ------------------------------------------------------------------------------
# VPC networking policy - required because the Lambda runs inside the VPC's
# private subnets (to create/manage the ENIs).
# ------------------------------------------------------------------------------
resource "aws_iam_role_policy_attachment" "vpc_access" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

# ------------------------------------------------------------------------------
# Attach all custom least-privilege policies to the execution role.
# ------------------------------------------------------------------------------
resource "aws_iam_role_policy_attachment" "cloudwatch_logs" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = aws_iam_policy.cloudwatch_logs.arn
}

resource "aws_iam_role_policy_attachment" "kinesis" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = aws_iam_policy.kinesis.arn
}

resource "aws_iam_role_policy_attachment" "s3" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = aws_iam_policy.s3.arn
}

resource "aws_iam_role_policy_attachment" "dynamodb" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = aws_iam_policy.dynamodb.arn
}

resource "aws_iam_role_policy_attachment" "sns" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = aws_iam_policy.sns.arn
}

resource "aws_iam_role_policy_attachment" "kms" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = aws_iam_policy.kms.arn
}
