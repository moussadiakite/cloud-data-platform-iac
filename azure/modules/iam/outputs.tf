# ------------------------------------------------------------------------------
# Managed Identity
# ------------------------------------------------------------------------------

output "managed_identity_id" {
  description = "Resource ID of the user-assigned managed identity."
  value       = azurerm_user_assigned_identity.this.id
}

output "managed_identity_principal_id" {
  description = "Principal (object) ID of the user-assigned managed identity."
  value       = azurerm_user_assigned_identity.this.principal_id
}

output "managed_identity_client_id" {
  description = "Client ID of the user-assigned managed identity."
  value       = azurerm_user_assigned_identity.this.client_id
}

# ------------------------------------------------------------------------------
# Role Assignments
# ------------------------------------------------------------------------------

output "role_assignment_ids" {
  description = "Map of custom role assignment keys to their resource IDs."
  value = merge(
    { for k, v in azurerm_role_assignment.custom : k => v.id },
    { for k, v in azurerm_role_assignment.managed_identity : k => v.id },
  )
}
