# ==============================================================================
# Security Groups Module
# ==============================================================================
# The Lambda function runs inside the private subnets (for a consistent,
# auditable network posture) and only needs outbound access - it reaches
# Kinesis, S3, DynamoDB, SNS and CloudWatch via AWS public endpoints (through
# the NAT Gateway) or optionally VPC endpoints. No inbound access is required.
# ==============================================================================

resource "aws_security_group" "lambda" {
  name_prefix = "${var.name_prefix}-lambda-"
  description = "Security group for the CloudXSecure log processor Lambda function."
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-lambda-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group_rule" "lambda_egress_https" {
  type              = "egress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.lambda.id
  description       = "Allow HTTPS egress to AWS service endpoints (Kinesis, S3, DynamoDB, SNS, CloudWatch, KMS)."
}

# Optional security group for future VPC-hosted resources (e.g. VPC endpoints
# interface ENIs) that only trust traffic originating from within the VPC.
resource "aws_security_group" "vpc_internal" {
  name_prefix = "${var.name_prefix}-vpc-internal-"
  description = "Security group allowing HTTPS traffic only from within the VPC CIDR (used by interface VPC endpoints)."
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTPS from within the VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-vpc-internal-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}
