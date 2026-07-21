variable "name_prefix" {
  description = "Naming prefix for resources."
  type        = string
}

variable "deletion_window_days" {
  description = "Waiting period (days) before the KMS key is deleted after being scheduled for deletion."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}
