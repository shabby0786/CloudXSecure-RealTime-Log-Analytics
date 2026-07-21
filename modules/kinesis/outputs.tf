output "stream_name" {
  description = "Name of the Kinesis Data Stream."
  value       = aws_kinesis_stream.logs.name
}

output "stream_arn" {
  description = "ARN of the Kinesis Data Stream."
  value       = aws_kinesis_stream.logs.arn
}
