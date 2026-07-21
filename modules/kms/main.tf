# ==============================================================================
# KMS Module
# Single customer-managed key shared by S3, DynamoDB, Kinesis and CloudWatch
# Logs for this project. Using one key simplifies key management while still
# giving full control over key policy, rotation, and access auditing.
# ==============================================================================

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

resource "aws_kms_key" "this" {
  description             = "CMK for ${var.name_prefix} log analytics pipeline (S3, DynamoDB, Kinesis, CloudWatch Logs)."
  deletion_window_in_days = var.deletion_window_days
  enable_key_rotation     = true

  policy = data.aws_iam_policy_document.key_policy.json

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-kms-key"
  })
}

resource "aws_kms_alias" "this" {
  name          = "alias/${var.name_prefix}-log-analytics"
  target_key_id = aws_kms_key.this.key_id
}

# Key policy: root account retains full admin access; CloudWatch Logs service
# for this account/region is granted the minimum permissions it needs to
# encrypt log data with this key.
data "aws_iam_policy_document" "key_policy" {
  statement {
    sid    = "EnableRootAccountFullAccess"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
    actions   = ["kms:*"]
    resources = ["*"]
  }

  statement {
    sid    = "AllowCloudWatchLogsUseOfKey"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["logs.${data.aws_region.current.name}.amazonaws.com"]
    }
    actions = [
      "kms:Encrypt*",
      "kms:Decrypt*",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:Describe*"
    ]
    resources = ["*"]
    condition {
      test     = "ArnEquals"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:*"]
    }
  }
}
