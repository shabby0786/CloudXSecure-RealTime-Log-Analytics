variable "name_prefix" {
  description = "Naming prefix for resources."
  type        = string
}

variable "kms_key_arn" {
  description = "ARN of the KMS key used to encrypt the topic."
  type        = string
}

variable "email_subscriptions" {
  description = "List of email addresses to subscribe to alarm notifications."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}
