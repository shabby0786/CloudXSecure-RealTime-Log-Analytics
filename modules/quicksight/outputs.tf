output "setup_guidance" {
  description = "Human-readable guidance for manually connecting QuickSight (not managed by Terraform)."
  value       = local.guidance
}

output "suggested_analysis_name" {
  description = "Suggested name to use when manually creating the QuickSight analysis."
  value       = local.suggested_analysis_name
}

output "suggested_dashboard_name" {
  description = "Suggested name to use when manually creating the QuickSight dashboard."
  value       = local.suggested_dashboard_name
}
