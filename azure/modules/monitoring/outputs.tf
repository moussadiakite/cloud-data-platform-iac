# ------------------------------------------------------------------------------
# Log Analytics Workspace
# ------------------------------------------------------------------------------

output "log_analytics_workspace_id" {
  description = "Resource ID of the Log Analytics Workspace."
  value       = azurerm_log_analytics_workspace.this.id
}

output "log_analytics_workspace_name" {
  description = "Name of the Log Analytics Workspace."
  value       = azurerm_log_analytics_workspace.this.name
}

# ------------------------------------------------------------------------------
# Application Insights
# ------------------------------------------------------------------------------

output "application_insights_id" {
  description = "Resource ID of the Application Insights instance."
  value       = azurerm_application_insights.this.id
}

output "application_insights_instrumentation_key" {
  description = "Instrumentation key for Application Insights telemetry ingestion."
  value       = azurerm_application_insights.this.instrumentation_key
  sensitive   = true
}

output "application_insights_connection_string" {
  description = "Connection string for Application Insights."
  value       = azurerm_application_insights.this.connection_string
  sensitive   = true
}

# ------------------------------------------------------------------------------
# Action Group
# ------------------------------------------------------------------------------

output "action_group_id" {
  description = "Resource ID of the Monitor Action Group."
  value       = azurerm_monitor_action_group.this.id
}
