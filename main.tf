# ==============================================================================
# CloudXSecure - Real-Time Log Analytics & Monitoring System
# Root Module: wires together all reusable modules
# ==============================================================================

# ------------------------------------------------------------------------------
# KMS - Customer-managed key used to encrypt S3, DynamoDB, Kinesis, CloudWatch Logs
# ------------------------------------------------------------------------------
module "kms" {
  source = "./modules/kms"

  name_prefix          = local.name_prefix
  deletion_window_days = var.kms_deletion_window_days
  tags                 = local.common_tags
}

# ------------------------------------------------------------------------------
# Networking - VPC, subnets, IGW, NAT, route tables
# ------------------------------------------------------------------------------
module "vpc" {
  source = "./modules/vpc"

  name_prefix          = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = var.availability_zones
  single_nat_gateway   = var.single_nat_gateway
  tags                 = local.common_tags
}

# ------------------------------------------------------------------------------
# Security Groups
# ------------------------------------------------------------------------------
module "security_groups" {
  source = "./modules/security_groups"

  name_prefix = local.name_prefix
  vpc_id      = module.vpc.vpc_id
  vpc_cidr    = var.vpc_cidr
  tags        = local.common_tags
}

# ------------------------------------------------------------------------------
# SNS - alerting topic
# ------------------------------------------------------------------------------
module "sns" {
  source = "./modules/sns"

  name_prefix         = local.name_prefix
  kms_key_arn         = module.kms.key_arn
  email_subscriptions = var.alarm_email_subscriptions
  tags                = local.common_tags
}

# ------------------------------------------------------------------------------
# S3 - raw log archive bucket
# ------------------------------------------------------------------------------
module "s3" {
  source = "./modules/s3"

  name_prefix                        = local.name_prefix
  kms_key_arn                        = module.kms.key_arn
  force_destroy                      = var.s3_force_destroy
  glacier_transition_days            = var.s3_glacier_transition_days
  noncurrent_version_expiration_days = var.s3_noncurrent_version_expiration_days
  tags                               = local.common_tags
}

# ------------------------------------------------------------------------------
# DynamoDB - processed metrics table
# ------------------------------------------------------------------------------
module "dynamodb" {
  source = "./modules/dynamodb"

  name_prefix    = local.name_prefix
  billing_mode   = var.dynamodb_billing_mode
  read_capacity  = var.dynamodb_read_capacity
  write_capacity = var.dynamodb_write_capacity
  kms_key_arn    = module.kms.key_arn
  tags           = local.common_tags
}

# ------------------------------------------------------------------------------
# Kinesis - real-time log ingestion stream
# ------------------------------------------------------------------------------
module "kinesis" {
  source = "./modules/kinesis"

  name_prefix     = local.name_prefix
  shard_count     = var.kinesis_shard_count
  retention_hours = var.kinesis_retention_hours
  kms_key_arn     = module.kms.key_arn
  tags            = local.common_tags
}

# ------------------------------------------------------------------------------
# CloudWatch - log group (created before Lambda so IAM policy can scope to it)
# ------------------------------------------------------------------------------
module "cloudwatch" {
  source = "./modules/cloudwatch"

  name_prefix                  = local.name_prefix
  aws_region                   = var.aws_region
  log_retention_days           = var.log_retention_days
  kms_key_arn                  = module.kms.key_arn
  lambda_function_name         = "${local.name_prefix}-log-processor"
  kinesis_stream_name          = module.kinesis.stream_name
  dynamodb_table_name          = module.dynamodb.table_name
  sns_topic_arn                = module.sns.topic_arn
  error_rate_alarm_threshold   = var.error_rate_alarm_threshold
  lambda_error_alarm_threshold = var.lambda_error_alarm_threshold
  tags                         = local.common_tags
}

# ------------------------------------------------------------------------------
# IAM - Lambda execution role & least-privilege policies
# ------------------------------------------------------------------------------
module "iam" {
  source = "./modules/iam"

  name_prefix        = local.name_prefix
  kinesis_stream_arn = module.kinesis.stream_arn
  s3_bucket_arn      = module.s3.bucket_arn
  dynamodb_table_arn = module.dynamodb.table_arn
  sns_topic_arn      = module.sns.topic_arn
  kms_key_arn        = module.kms.key_arn
  log_group_arn      = module.cloudwatch.log_group_arn
  tags               = local.common_tags
}

# ------------------------------------------------------------------------------
# Lambda - log processor function, triggered by Kinesis
# ------------------------------------------------------------------------------
module "lambda" {
  source = "./modules/lambda"

  name_prefix         = local.name_prefix
  execution_role_arn  = module.iam.lambda_execution_role_arn
  kinesis_stream_arn  = module.kinesis.stream_arn
  s3_bucket_name      = module.s3.bucket_name
  dynamodb_table_name = module.dynamodb.table_name
  sns_topic_arn       = module.sns.topic_arn
  kms_key_arn         = module.kms.key_arn
  memory_size         = var.lambda_memory_size
  timeout             = var.lambda_timeout
  batch_size          = var.lambda_batch_size
  log_group_name      = module.cloudwatch.log_group_name
  subnet_ids          = module.vpc.private_subnet_ids
  security_group_ids  = [module.security_groups.lambda_sg_id]
  environment         = var.environment
  tags                = local.common_tags

  depends_on = [module.cloudwatch]
}

# ------------------------------------------------------------------------------
# QuickSight - documentation-only module (no supported TF resources for
# dashboards/analyses at the time of writing). Emits guidance output.
# ------------------------------------------------------------------------------
module "quicksight" {
  source = "./modules/quicksight"

  name_prefix         = local.name_prefix
  enabled             = var.enable_quicksight
  s3_bucket_name      = module.s3.bucket_name
  dynamodb_table_name = module.dynamodb.table_name
}
