variable "name_prefix" {
  description = "Naming prefix for resources."
  type        = string
}

variable "kms_key_arn" {
  description = "ARN of the KMS key used to encrypt bucket contents."
  type        = string
}

variable "force_destroy" {
  description = "Allow Terraform to delete the bucket even if it contains objects."
  type        = bool
  default     = false
}

variable "glacier_transition_days" {
  description = "Number of days after which objects transition to Glacier storage class."
  type        = number
  default     = 90
}

variable "noncurrent_version_expiration_days" {
  description = "Number of days after which non-current object versions expire."
  type        = number
  default     = 365
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}
