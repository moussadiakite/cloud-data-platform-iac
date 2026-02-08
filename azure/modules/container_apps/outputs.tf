# -----------------------------------------------------------------------------
# Container App Environment Outputs
# -----------------------------------------------------------------------------

output "environment_id" {
  value       = azurerm_container_app_environment.main.id
  description = "The resource ID of the Container App Environment."
}

# -----------------------------------------------------------------------------
# Container App Outputs
# -----------------------------------------------------------------------------

output "app_urls" {
  value = {
    for key, app in azurerm_container_app.main : key => app.ingress[0].fqdn
  }
  description = "A map of container app names to their fully qualified domain names (FQDNs)."
}

output "app_ids" {
  value = {
    for key, app in azurerm_container_app.main : key => app.id
  }
  description = "A map of container app names to their resource IDs."
}
