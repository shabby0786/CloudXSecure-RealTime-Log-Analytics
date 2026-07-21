variable "name_prefix" {
  description = "Naming prefix for resources."
  type        = string
}

variable "kinesis_stream_arn" {
  description = "ARN of the Kinesis stream the Lambda reads from."
  type        = string
}

variable "s3_bucket_arn" {
  description = "ARN of the S3 bucket the Lambda archives logs to."
  type        = string
}

variable "dynamodb_table_arn" {
  description = "ARN of the DynamoDB table the Lambda writes metrics to."
  type        = string
}

variable "sns_topic_arn" {
  description = "ARN of the SNS topic the Lambda publishes failure notifications to."
  type        = string
}

variable "kms_key_arn" {
  description = "ARN of the KMS key used across the pipeline."
  type        = string
}

variable "log_group_arn" {
  description = "ARN of the CloudWatch Log Group the Lambda writes logs to."
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}
