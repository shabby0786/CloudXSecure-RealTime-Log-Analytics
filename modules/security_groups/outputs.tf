output "lambda_sg_id" {
  description = "ID of the Lambda security group."
  value       = aws_security_group.lambda.id
}

output "vpc_internal_sg_id" {
  description = "ID of the VPC-internal security group (for optional VPC endpoints)."
  value       = aws_security_group.vpc_internal.id
}
