# ==============================================================================
# Root Module Outputs
# ==============================================================================

output "vpc_id" {
  description = "ID of the VPC."
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets."
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = module.vpc.private_subnet_ids
}

output "lambda_function_arn" {
  description = "ARN of the log processor Lambda function."
  value       = module.lambda.function_arn
}

output "lambda_function_name" {
  description = "Name of the log processor Lambda function."
  value       = module.lambda.function_name
}

output "kinesis_stream_name" {
  description = "Name of the Kinesis Data Stream."
  value       = module.kinesis.stream_name
}

output "kinesis_stream_arn" {
  description = "ARN of the Kinesis Data Stream."
  value       = module.kinesis.stream_arn
}

output "s3_bucket_name" {
  description = "Name of the S3 log archive bucket."
  value       = module.s3.bucket_name
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB metrics table."
  value       = module.dynamodb.table_name
}

output "cloudwatch_dashboard_name" {
  description = "Name of the CloudWatch dashboard."
  value       = module.cloudwatch.dashboard_name
}

output "cloudwatch_dashboard_url" {
  description = "Direct URL to the CloudWatch dashboard."
  value       = module.cloudwatch.dashboard_url
}

output "sns_topic_arn" {
  description = "ARN of the SNS alerting topic."
  value       = module.sns.topic_arn
}

output "kms_key_arn" {
  description = "ARN of the KMS key used for encryption."
  value       = module.kms.key_arn
}

output "quicksight_guidance" {
  description = "Manual setup guidance for QuickSight (not managed by Terraform)."
  value       = module.quicksight.setup_guidance
}
