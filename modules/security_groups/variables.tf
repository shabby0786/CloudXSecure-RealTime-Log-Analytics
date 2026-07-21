variable "name_prefix" {
  description = "Naming prefix for resources."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC to create security groups in."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC (used to scope any internal-only rules)."
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}
