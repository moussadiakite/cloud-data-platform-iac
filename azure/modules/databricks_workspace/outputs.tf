# -----------------------------------------------------------------------------
# Workspace Outputs
# -----------------------------------------------------------------------------

output "workspace_id" {
  value       = azurerm_databricks_workspace.this.id
  description = "The resource ID of the Databricks workspace."
}

output "workspace_url" {
  value       = azurerm_databricks_workspace.this.workspace_url
  description = "The URL of the Databricks workspace for browser access."
}

# -----------------------------------------------------------------------------
# Managed Resource Group Outputs
# -----------------------------------------------------------------------------

output "managed_resource_group_id" {
  value       = azurerm_databricks_workspace.this.managed_resource_group_id
  description = "The resource ID of the managed resource group created by Databricks."
}

# -----------------------------------------------------------------------------
# Access Connector Outputs
# -----------------------------------------------------------------------------

output "access_connector_id" {
  value       = azurerm_databricks_access_connector.this.id
  description = "The resource ID of the Databricks Access Connector for Unity Catalog."
}

output "access_connector_identity_principal_id" {
  value       = azurerm_databricks_access_connector.this.identity[0].principal_id
  description = "The principal ID of the system-assigned managed identity on the Access Connector."
}

# -----------------------------------------------------------------------------
# Secret Scope Outputs
# -----------------------------------------------------------------------------

output "secret_scope_name" {
  value       = length(databricks_secret_scope.keyvault) > 0 ? databricks_secret_scope.keyvault[0].name : null
  description = "The name of the Key Vault-backed secret scope, or null if not created."
}
