variable "name_prefix" {
  description = "Naming prefix (used only to build suggested QuickSight resource names in the guidance output)."
  type        = string
}

variable "enabled" {
  description = "Purely informational flag reflected back in the guidance output; does not provision any QuickSight resources either way (see main.tf for why)."
  type        = bool
  default     = false
}

variable "s3_bucket_name" {
  description = "Name of the S3 log archive bucket, referenced in the manual setup guidance text."
  type        = string
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB metrics table, referenced in the manual setup guidance text."
  type        = string
}
