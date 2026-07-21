variable "name_prefix" {
  description = "Naming prefix for resources."
  type        = string
}

variable "aws_region" {
  description = "AWS region (used to build the dashboard console URL)."
  type        = string
}

variable "log_retention_days" {
  description = "Retention period in days for the Lambda log group."
  type        = number
  default     = 30
}

variable "kms_key_arn" {
  description = "ARN of the KMS key used to encrypt log data."
  type        = string
}

variable "lambda_function_name" {
  description = "Name of the Lambda function whose logs/metrics are tracked (log group is named /aws/lambda/<this>)."
  type        = string
}

variable "kinesis_stream_name" {
  description = "Name of the Kinesis stream to show on the dashboard."
  type        = string
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table to show on the dashboard."
  type        = string
}

variable "sns_topic_arn" {
  description = "ARN of the SNS topic to notify on alarm."
  type        = string
}

variable "error_rate_alarm_threshold" {
  description = "Threshold for the custom ERROR-log-count alarm."
  type        = number
  default     = 10
}

variable "lambda_error_alarm_threshold" {
  description = "Threshold for the Lambda function errors alarm."
  type        = number
  default     = 1
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}
