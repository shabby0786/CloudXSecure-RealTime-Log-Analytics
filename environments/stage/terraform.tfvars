project_name = "cloudxsecure"
environment  = "stage"
aws_region   = "ap-south-1"

vpc_cidr             = "10.1.0.0/16"
public_subnet_cidrs  = ["10.1.1.0/24", "10.1.2.0/24"]
private_subnet_cidrs = ["10.1.11.0/24", "10.1.12.0/24"]
availability_zones   = ["ap-south-1a", "ap-south-1b"]
single_nat_gateway   = true

kinesis_shard_count     = 2
kinesis_retention_hours = 48

lambda_memory_size = 256
lambda_timeout     = 60
lambda_batch_size  = 100

s3_force_destroy                      = false
s3_glacier_transition_days            = 60
s3_noncurrent_version_expiration_days = 365

dynamodb_billing_mode = "PAY_PER_REQUEST"

log_retention_days = 14

alarm_email_subscriptions = []

error_rate_alarm_threshold   = 10
lambda_error_alarm_threshold = 5

kms_deletion_window_days = 14
enable_quicksight        = false

tags = {
  CostCenter = "engineering-stage"
}
