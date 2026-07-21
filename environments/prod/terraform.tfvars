project_name = "cloudxsecure"
environment  = "prod"
aws_region   = "ap-south-1"

vpc_cidr             = "10.2.0.0/16"
public_subnet_cidrs  = ["10.2.1.0/24", "10.2.2.0/24"]
private_subnet_cidrs = ["10.2.11.0/24", "10.2.12.0/24"]
availability_zones   = ["ap-south-1a", "ap-south-1b"]
single_nat_gateway   = false # one NAT Gateway per AZ for high availability

kinesis_shard_count     = 4
kinesis_retention_hours = 168 # 7 days

lambda_memory_size = 512
lambda_timeout     = 90
lambda_batch_size  = 100

s3_force_destroy                      = false
s3_glacier_transition_days            = 90
s3_noncurrent_version_expiration_days = 730

dynamodb_billing_mode = "PAY_PER_REQUEST"

log_retention_days = 30

alarm_email_subscriptions = ["oncall@example.com"]

error_rate_alarm_threshold   = 20
lambda_error_alarm_threshold = 10

kms_deletion_window_days = 30
enable_quicksight        = true

tags = {
  CostCenter = "engineering-prod"
}
