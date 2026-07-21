# ==============================================================================
# Local Values
# ==============================================================================

locals {
  # Naming convention: <project>-<environment>-<resource>
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = merge(
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
      Repository  = "CloudXSecure-RealTime-Log-Analytics"
    },
    var.tags
  )
}
