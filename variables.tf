# ==============================================================================
# Root Module Variables
# ==============================================================================

variable "project_name" {
  description = "Name of the project, used as a prefix for resource naming."
  type        = string
  default     = "cloudxsecure"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}$", var.project_name))
    error_message = "project_name must be lowercase alphanumeric/hyphens, start with a letter, and be 2-31 chars long."
  }
}

variable "environment" {
  description = "Deployment environment (dev, stage, prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "stage", "prod"], var.environment)
    error_message = "environment must be one of: dev, stage, prod."
  }
}

variable "aws_region" {
  description = "AWS region to deploy resources into."
  type        = string
  default     = "ap-south-1"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for the 2 public subnets."
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]

  validation {
    condition     = length(var.public_subnet_cidrs) == 2
    error_message = "Exactly 2 public subnet CIDRs are required."
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for the 2 private subnets."
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]

  validation {
    condition     = length(var.private_subnet_cidrs) == 2
    error_message = "Exactly 2 private subnet CIDRs are required."
  }
}

variable "availability_zones" {
  description = "List of 2 availability zones to spread subnets across."
  type        = list(string)
  default     = ["ap-south-1a", "ap-south-1b"]

  validation {
    condition     = length(var.availability_zones) == 2
    error_message = "Exactly 2 availability zones are required."
  }
}

variable "single_nat_gateway" {
  description = "If true, deploy a single NAT Gateway (cheaper, non-HA) instead of one per AZ."
  type        = bool
  default     = true
}

variable "kinesis_shard_count" {
  description = "Number of shards for the Kinesis Data Stream."
  type        = number
  default     = 1

  validation {
    condition     = var.kinesis_shard_count >= 1 && var.kinesis_shard_count <= 50
    error_message = "kinesis_shard_count must be between 1 and 50."
  }
}

variable "kinesis_retention_hours" {
  description = "Data retention period (hours) for the Kinesis stream."
  type        = number
  default     = 24

  validation {
    condition     = var.kinesis_retention_hours >= 24 && var.kinesis_retention_hours <= 8760
    error_message = "kinesis_retention_hours must be between 24 and 8760."
  }
}

variable "lambda_memory_size" {
  description = "Memory (MB) allocated to the log processor Lambda."
  type        = number
  default     = 256

  validation {
    condition     = var.lambda_memory_size >= 128 && var.lambda_memory_size <= 10240
    error_message = "lambda_memory_size must be between 128 and 10240 MB."
  }
}

variable "lambda_timeout" {
  description = "Timeout (seconds) for the log processor Lambda."
  type        = number
  default     = 60

  validation {
    condition     = var.lambda_timeout >= 3 && var.lambda_timeout <= 900
    error_message = "lambda_timeout must be between 3 and 900 seconds."
  }
}

variable "lambda_batch_size" {
  description = "Number of Kinesis records to batch per Lambda invocation."
  type        = number
  default     = 100
}

variable "s3_force_destroy" {
  description = "Allow Terraform to destroy the S3 bucket even if it contains objects (use with caution, dev only)."
  type        = bool
  default     = false
}

variable "s3_glacier_transition_days" {
  description = "Number of days after which archived logs transition to Glacier."
  type        = number
  default     = 90
}

variable "s3_noncurrent_version_expiration_days" {
  description = "Number of days after which non-current object versions are permanently deleted."
  type        = number
  default     = 365
}

variable "dynamodb_billing_mode" {
  description = "DynamoDB billing mode: PAY_PER_REQUEST or PROVISIONED."
  type        = string
  default     = "PAY_PER_REQUEST"

  validation {
    condition     = contains(["PAY_PER_REQUEST", "PROVISIONED"], var.dynamodb_billing_mode)
    error_message = "dynamodb_billing_mode must be PAY_PER_REQUEST or PROVISIONED."
  }
}

variable "dynamodb_read_capacity" {
  description = "Read capacity units (only used when billing mode is PROVISIONED)."
  type        = number
  default     = 5
}

variable "dynamodb_write_capacity" {
  description = "Write capacity units (only used when billing mode is PROVISIONED)."
  type        = number
  default     = 5
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention period in days."
  type        = number
  default     = 30

  validation {
    condition = contains([
      1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731,
      1096, 1827, 2192, 2557, 2922, 3288, 3653, 0
    ], var.log_retention_days)
    error_message = "log_retention_days must be a valid CloudWatch Logs retention value."
  }
}

variable "alarm_email_subscriptions" {
  description = "List of email addresses subscribed to the SNS alert topic. Each will need to confirm the subscription via email."
  type        = list(string)
  default     = []
}

variable "error_rate_alarm_threshold" {
  description = "Number of ERROR-level log entries within the evaluation period that triggers a CloudWatch alarm."
  type        = number
  default     = 10
}

variable "lambda_error_alarm_threshold" {
  description = "Number of Lambda function errors within the evaluation period that triggers a CloudWatch alarm."
  type        = number
  default     = 1
}

variable "kms_deletion_window_days" {
  description = "Waiting period (days) before a disabled/scheduled-for-deletion KMS key is deleted."
  type        = number
  default     = 30

  validation {
    condition     = var.kms_deletion_window_days >= 7 && var.kms_deletion_window_days <= 30
    error_message = "kms_deletion_window_days must be between 7 and 30."
  }
}

variable "enable_quicksight" {
  description = "Whether to output QuickSight setup guidance (QuickSight itself is configured manually; see docs/Architecture.md)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Additional tags to apply to all resources."
  type        = map(string)
  default     = {}
}
