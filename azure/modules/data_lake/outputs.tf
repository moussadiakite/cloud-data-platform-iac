# -----------------------------------------------------------------------------
# Storage Account Outputs
# -----------------------------------------------------------------------------

output "storage_account_id" {
  value       = azurerm_storage_account.data_lake.id
  description = "The resource ID of the Data Lake Storage Gen2 account."
}

output "storage_account_name" {
  value       = azurerm_storage_account.data_lake.name
  description = "The name of the Data Lake Storage Gen2 account."
}

output "primary_dfs_endpoint" {
  value       = azurerm_storage_account.data_lake.primary_dfs_endpoint
  description = "The primary DFS (Data Lake) endpoint URL for the storage account."
}

# -----------------------------------------------------------------------------
# Container Outputs
# -----------------------------------------------------------------------------

output "container_ids" {
  value = {
    for name, fs in azurerm_storage_data_lake_gen2_filesystem.containers :
    name => fs.id
  }
  description = "A map of Data Lake Gen2 filesystem (container) names to their resource IDs."
}

# -----------------------------------------------------------------------------
# Access Key Output
# -----------------------------------------------------------------------------

output "primary_access_key" {
  value       = azurerm_storage_account.data_lake.primary_access_key
  description = "The primary access key for the Data Lake Storage Gen2 account."
  sensitive   = true
}
