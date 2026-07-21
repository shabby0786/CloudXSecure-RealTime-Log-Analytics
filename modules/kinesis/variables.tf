variable "name_prefix" {
  description = "Naming prefix for resources."
  type        = string
}

variable "shard_count" {
  description = "Number of shards for the Kinesis Data Stream."
  type        = number
  default     = 1
}

variable "retention_hours" {
  description = "Data retention period in hours."
  type        = number
  default     = 24
}

variable "kms_key_arn" {
  description = "ARN of the KMS key used to encrypt stream data."
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}
