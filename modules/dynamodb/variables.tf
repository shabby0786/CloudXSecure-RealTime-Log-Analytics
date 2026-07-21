variable "name_prefix" {
  description = "Naming prefix for resources."
  type        = string
}

variable "billing_mode" {
  description = "DynamoDB billing mode: PAY_PER_REQUEST or PROVISIONED."
  type        = string
  default     = "PAY_PER_REQUEST"
}

variable "read_capacity" {
  description = "Read capacity units (used only when billing_mode is PROVISIONED)."
  type        = number
  default     = 5
}

variable "write_capacity" {
  description = "Write capacity units (used only when billing_mode is PROVISIONED)."
  type        = number
  default     = 5
}

variable "kms_key_arn" {
  description = "ARN of the KMS key used to encrypt the table."
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}
