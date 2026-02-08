/**
 * # IAM Module
 *
 * This module manages identity and access management for the cloud data platform,
 * including managed identities and role assignments.
 *
 * ## Features
 *
 * - User-assigned managed identity for data platform services
 * - Flexible role assignments via a list of objects (principal, role, scope)
 * - Automatic Storage Blob Data Contributor role on the data lake
 * - Automatic Contributor role on the Databricks workspace
 *
 * ## Usage
 *
 * ```hcl
 * module "iam" {
 *   source = "./modules/iam"
 *
 *   resource_group_name = azurerm_resource_group.main.name
 *   location            = azurerm_resource_group.main.location
 *   project_name        = "cdp"
 *   environment         = "prod"
 *
 *   data_lake_id            = module.storage.data_lake_id
 *   databricks_workspace_id = module.databricks.workspace_id
 *
 *   role_assignments = [
 *     {
 *       principal_id         = "00000000-0000-0000-0000-000000000001"
 *       role_definition_name = "Reader"
 *       scope                = azurerm_resource_group.main.id
 *     },
 *   ]
 *
 *   tags = {
 *     ManagedBy = "Terraform"
 *   }
 * }
 * ```
 */

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  default_tags = {
    Project     = var.project_name
    Environment = var.environment
    Module      = "iam"
    ManagedBy   = "Terraform"
  }

  tags = merge(local.default_tags, var.tags)

  # Build a map keyed by a unique identifier for the for_each on role assignments.
  role_assignments_map = {
    for idx, ra in var.role_assignments :
    "${ra.principal_id}-${ra.role_definition_name}-${idx}" => ra
  }

  # Managed identity additional role assignments — only created when the
  # corresponding resource ID is provided.
  managed_identity_roles = merge(
    var.data_lake_id != "" ? {
      "mi-storage-blob-data-contributor" = {
        scope                = var.data_lake_id
        role_definition_name = "Storage Blob Data Contributor"
      }
    } : {},
    var.databricks_workspace_id != "" ? {
      "mi-databricks-contributor" = {
        scope                = var.databricks_workspace_id
        role_definition_name = "Contributor"
      }
    } : {},
  )
}

# ------------------------------------------------------------------------------
# Data Sources
# ------------------------------------------------------------------------------

data "azurerm_client_config" "current" {}

# ------------------------------------------------------------------------------
# User-Assigned Managed Identity
# ------------------------------------------------------------------------------

resource "azurerm_user_assigned_identity" "this" {
  name                = "${local.name_prefix}-identity"
  location            = var.location
  resource_group_name = var.resource_group_name

  tags = local.tags
}

# ------------------------------------------------------------------------------
# Custom Role Assignments (from variable)
# ------------------------------------------------------------------------------

resource "azurerm_role_assignment" "custom" {
  for_each = local.role_assignments_map

  principal_id         = each.value.principal_id
  role_definition_name = each.value.role_definition_name
  scope                = each.value.scope
}

# ------------------------------------------------------------------------------
# Managed Identity Role Assignments (Data Lake + Databricks)
# ------------------------------------------------------------------------------

resource "azurerm_role_assignment" "managed_identity" {
  for_each = local.managed_identity_roles

  principal_id         = azurerm_user_assigned_identity.this.principal_id
  role_definition_name = each.value.role_definition_name
  scope                = each.value.scope
}
