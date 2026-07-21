output "table_name" {
  description = "Name of the DynamoDB metrics table."
  value       = aws_dynamodb_table.metrics.name
}

output "table_arn" {
  description = "ARN of the DynamoDB metrics table."
  value       = aws_dynamodb_table.metrics.arn
}
