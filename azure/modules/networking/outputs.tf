# -----------------------------------------------------------------------------
# Virtual Network Outputs
# -----------------------------------------------------------------------------

output "vnet_id" {
  value       = azurerm_virtual_network.main.id
  description = "The resource ID of the virtual network."
}

output "vnet_name" {
  value       = azurerm_virtual_network.main.name
  description = "The name of the virtual network."
}

# -----------------------------------------------------------------------------
# Subnet Outputs
# -----------------------------------------------------------------------------

output "subnet_ids" {
  value = {
    databricks-public  = azurerm_subnet.main["databricks-public"].id
    databricks-private = azurerm_subnet.main["databricks-private"].id
    container-apps     = azurerm_subnet.main["container-apps"].id
    private-endpoints  = azurerm_subnet.main["private-endpoints"].id
  }
  description = "A map of subnet names to their resource IDs."
}

# -----------------------------------------------------------------------------
# Network Security Group Outputs
# -----------------------------------------------------------------------------

output "nsg_ids" {
  value = {
    databricks-public  = azurerm_network_security_group.main["databricks-public"].id
    databricks-private = azurerm_network_security_group.main["databricks-private"].id
    container-apps     = azurerm_network_security_group.main["container-apps"].id
    private-endpoints  = azurerm_network_security_group.main["private-endpoints"].id
  }
  description = "A map of subnet names to their associated Network Security Group resource IDs."
}

# -----------------------------------------------------------------------------
# Private DNS Zone Outputs
# -----------------------------------------------------------------------------

output "private_dns_zone_ids" {
  value = {
    blob       = azurerm_private_dns_zone.main["blob"].id
    dfs        = azurerm_private_dns_zone.main["dfs"].id
    databricks = azurerm_private_dns_zone.main["databricks"].id
  }
  description = "A map of Private DNS zone short names (blob, dfs, databricks) to their resource IDs."
}
