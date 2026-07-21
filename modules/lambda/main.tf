# =====================================================================
# modules/lambda
# Log processor Lambda: packaged from lambda/log_processor.py, deployed
# inside the private subnets, triggered by the Kinesis Data Stream.
#
# NOTE: this module does NOT create a CloudWatch Log Group. The group
# is created by modules/cloudwatch (so modules/iam can scope the
# Lambda's logging permissions to its exact ARN before the function
# exists), and this module receives its name via var.log_group_name
# purely for explicit dependency/documentation purposes.
# =====================================================================

data "archive_file" "log_processor" {
  type        = "zip"
  source_file = "${path.root}/lambda/log_processor.py"
  output_path = "${path.module}/build/log_processor.zip"
}

resource "aws_lambda_function" "log_processor" {
  function_name = "${var.name_prefix}-log-processor"
  description   = "Parses Kinesis log records, calculates metrics, writes to DynamoDB, archives to S3."
  role          = var.execution_role_arn
  handler       = "log_processor.lambda_handler"
  runtime       = var.runtime
  memory_size   = var.memory_size
  timeout       = var.timeout

  filename         = data.archive_file.log_processor.output_path
  source_code_hash = data.archive_file.log_processor.output_base64sha256

  kms_key_arn = var.kms_key_arn

  vpc_config {
    subnet_ids         = var.subnet_ids
    security_group_ids = var.security_group_ids
  }

  environment {
    variables = {
      DYNAMODB_TABLE                   = var.dynamodb_table_name
      S3_BUCKET                        = var.s3_bucket_name
      SNS_TOPIC_ARN                    = var.sns_topic_arn
      ENVIRONMENT                      = var.environment
      BATCH_ERROR_RATE_ALERT_THRESHOLD = var.batch_error_rate_alert_threshold
    }
  }

  tracing_config {
    mode = "Active"
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-log-processor"
  })
}

resource "aws_lambda_event_source_mapping" "kinesis_trigger" {
  event_source_arn                   = var.kinesis_stream_arn
  function_name                      = aws_lambda_function.log_processor.arn
  starting_position                  = var.starting_position
  batch_size                         = var.batch_size
  maximum_batching_window_in_seconds = 5
  parallelization_factor             = 1
  bisect_batch_on_function_error     = true

  maximum_retry_attempts        = 3
  maximum_record_age_in_seconds = 3600
}
