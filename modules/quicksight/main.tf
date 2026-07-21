# =====================================================================
# modules/quicksight
# ---------------------------------------------------------------------
# Intentionally documentation-only.
#
# Terraform's AWS provider support for Amazon QuickSight is limited
# and does not reliably cover data source/dataset creation from
# DynamoDB or S3 for a "day 1" deployment. QuickSight also requires an
# interactive account "sign-up" step per AWS account/region the first
# time it's used, which cannot be automated via Terraform.
#
# This module exists as a placeholder so the pipeline shows QuickSight
# as a first-class part of the architecture and produces suggested
# resource names + a guidance string for manual setup. No AWS
# resources are created here.
#
# See docs/Architecture.md and docs/Deployment-Guide.md for the manual
# QuickSight setup steps (connect to the S3 archive via Athena/Glue,
# or export DynamoDB metrics to S3 first).
# =====================================================================

locals {
  suggested_analysis_name  = "${var.name_prefix}-log-analytics-analysis"
  suggested_dashboard_name = "${var.name_prefix}-log-analytics-quicksight-dashboard"

  guidance = var.enabled ? join(" ", [
    "QuickSight is NOT provisioned by Terraform.",
    "Follow docs/Deployment-Guide.md to connect it manually to the S3 log",
    "archive bucket '${var.s3_bucket_name}' (via Athena/Glue over the",
    "raw-logs/ prefix) and/or export the DynamoDB table",
    "'${var.dynamodb_table_name}' to S3 for analysis.",
    "Suggested analysis name: ${local.suggested_analysis_name}.",
    "Suggested dashboard name: ${local.suggested_dashboard_name}."
    ]) : join(" ", [
    "QuickSight setup was not requested (enable_quicksight = false).",
    "Set enable_quicksight = true and re-apply for setup guidance",
    "referencing this environment's actual S3 bucket and DynamoDB table."
  ])
}
