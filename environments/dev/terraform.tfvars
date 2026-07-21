project_name = "cloudxsecure"
environment  = "dev"
aws_region   = "ap-south-1"

vpc_cidr             = "10.0.0.0/16"
public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24"]
availability_zones   = ["ap-south-1a", "ap-south-1b"]
single_nat_gateway   = true

kinesis_shard_count     = 1
kinesis_retention_hours = 24

lambda_memory_size = 256
lambda_timeout     = 60
lambda_batch_size  = 100

s3_force_destroy                      = true
s3_glacier_transition_days            = 30
s3_noncurrent_version_expiration_days = 180

dynamodb_billing_mode = "PAY_PER_REQUEST"

log_retention_days = 7

alarm_email_subscriptions = []

error_rate_alarm_threshold   = 10
lambda_error_alarm_threshold = 5

kms_deletion_window_days = 7
enable_quicksight        = false

tags = {
  CostCenter = "engineering-dev"
}
