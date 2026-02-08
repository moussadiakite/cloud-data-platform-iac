/**
 * # Azure Databricks Workspace Module
 *
 * This module provisions an Azure Databricks workspace for the cloud data
 * platform, including:
 *
 * - A Databricks Workspace with premium SKU, VNet injection (custom public
 *   and private subnets), and optional secure cluster connectivity (no public IP)
 * - A managed resource group for Databricks-managed infrastructure
 * - A Databricks Access Connector with system-assigned managed identity for
 *   Unity Catalog integration
 * - An optional Azure Key Vault-backed secret scope for secure credential storage
 * - A cluster policy to enforce cost controls (max workers, autotermination,
 *   allowed node types, and pinned Spark version)
 *
 * ## Usage
 *
 * ```hcl
 * module "databricks_workspace" {
 *   source = "./modules/databricks_workspace"
 *
 *   resource_group_name  = azurerm_resource_group.main.name
 *   location             = azurerm_resource_group.main.location
 *   project_name         = "myproject"
 *   environment          = "dev"
 *
 *   vnet_id             = module.networking.vnet_id
 *   public_subnet_name  = module.networking.subnet_names["databricks-public"]
 *   private_subnet_name = module.networking.subnet_names["databricks-private"]
 *   no_public_ip        = true
 *
 *   key_vault_id       = module.key_vault.id
 *   key_vault_dns_name = module.key_vault.vault_uri
 *
 *   tags = {
 *     Team = "data-engineering"
 *   }
 * }
 * ```
 */

# -----------------------------------------------------------------------------
# Local values
# -----------------------------------------------------------------------------

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  managed_rg_name = var.managed_resource_group_name != "" ? var.managed_resource_group_name : "${local.name_prefix}-dbw-managed-rg"

  default_tags = {
    Module      = "databricks_workspace"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }

  tags = merge(local.default_tags, var.tags)
}

# -----------------------------------------------------------------------------
# Databricks Workspace
# -----------------------------------------------------------------------------

resource "azurerm_databricks_workspace" "this" {
  name                        = "${local.name_prefix}-dbw"
  resource_group_name         = var.resource_group_name
  location                    = var.location
  sku                         = var.sku
  managed_resource_group_name = local.managed_rg_name

  custom_parameters {
    public_subnet_name                                  = var.public_subnet_name
    private_subnet_name                                 = var.private_subnet_name
    virtual_network_id                                  = var.vnet_id
    no_public_ip                                        = var.no_public_ip
    public_subnet_network_security_group_association_id = null
  }

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Access Connector (Unity Catalog)
# -----------------------------------------------------------------------------

resource "azurerm_databricks_access_connector" "this" {
  name                = "${local.name_prefix}-dbw-ac"
  resource_group_name = var.resource_group_name
  location            = var.location

  identity {
    type = "SystemAssigned"
  }

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Key Vault Secret Scope (conditional)
# -----------------------------------------------------------------------------

resource "databricks_secret_scope" "keyvault" {
  count = var.key_vault_id != "" ? 1 : 0

  name = "${local.name_prefix}-kv-scope"

  keyvault_metadata {
    resource_id = var.key_vault_id
    dns_name    = var.key_vault_dns_name
  }
}

# -----------------------------------------------------------------------------
# Cluster Policy (cost controls)
# -----------------------------------------------------------------------------

resource "databricks_cluster_policy" "cost_control" {
  name = "${local.name_prefix}-cost-control-policy"

  definition = jsonencode({
    "autotermination_minutes" : {
      "type" : "range",
      "maxValue" : 120,
      "defaultValue" : 30
    },
    "num_workers" : {
      "type" : "range",
      "minValue" : 0,
      "maxValue" : 10,
      "defaultValue" : 1
    },
    "node_type_id" : {
      "type" : "allowlist",
      "values" : [
        "Standard_DS3_v2",
        "Standard_DS4_v2"
      ],
      "defaultValue" : "Standard_DS3_v2"
    },
    "spark_version" : {
      "type" : "fixed",
      "value" : "13.3.x-scala2.12"
    },
    "custom_tags.CostCenter" : {
      "type" : "fixed",
      "value" : var.project_name
    }
  })
}
