/**
 * # Azure Data Lake Module
 *
 * This module provisions an Azure Data Lake Storage Gen2 account for the
 * cloud data platform, including:
 *
 * - A Storage Account with HNS enabled (ADLS Gen2), configurable replication,
 *   HTTPS-only, TLS 1.2 minimum, and infrastructure encryption
 * - Data Lake Gen2 filesystems for the medallion architecture (bronze, silver, gold)
 * - Lifecycle management policies: cool tiering and retention for bronze,
 *   cool tiering for silver
 * - Network rules with default deny, subnet allowlisting, and AzureServices bypass
 * - A Private Endpoint for the DFS sub-resource (optional)
 *
 * ## Usage
 *
 * ```hcl
 * module "data_lake" {
 *   source = "./modules/data_lake"
 *
 *   resource_group_name = azurerm_resource_group.main.name
 *   location            = azurerm_resource_group.main.location
 *   project_name        = "myproject"
 *   environment         = "dev"
 *
 *   replication_type           = "LRS"
 *   allowed_subnet_ids         = [module.networking.subnet_ids["private-endpoints"]]
 *   private_endpoint_subnet_id = module.networking.subnet_ids["private-endpoints"]
 *   private_dns_zone_id        = module.networking.private_dns_zone_ids["dfs"]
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

  # Storage account names must be 3-24 chars, lowercase alphanumeric only.
  # Strip hyphens from the prefix and append "dlk".
  storage_account_name = lower(
    substr(
      replace("${var.project_name}${var.environment}dlk", "-", ""),
      0,
      24
    )
  )

  default_tags = {
    Module      = "data_lake"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }

  tags = merge(local.default_tags, var.tags)
}

# -----------------------------------------------------------------------------
# Storage Account (ADLS Gen2)
# -----------------------------------------------------------------------------

resource "azurerm_storage_account" "data_lake" {
  name                = local.storage_account_name
  resource_group_name = var.resource_group_name
  location            = var.location

  account_tier             = "Standard"
  account_replication_type = var.replication_type
  account_kind             = "StorageV2"
  is_hns_enabled           = true

  # Security settings
  enable_https_traffic_only         = true
  min_tls_version                   = "TLS1_2"
  infrastructure_encryption_enabled = true

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Data Lake Gen2 Filesystems (Containers)
# -----------------------------------------------------------------------------

resource "azurerm_storage_data_lake_gen2_filesystem" "containers" {
  for_each = toset(var.containers)

  name               = each.value
  storage_account_id = azurerm_storage_account.data_lake.id

  properties = {
    layer = each.value
  }
}

# -----------------------------------------------------------------------------
# Lifecycle Management Policy
# -----------------------------------------------------------------------------

resource "azurerm_storage_management_policy" "data_lake" {
  storage_account_id = azurerm_storage_account.data_lake.id

  # Bronze layer: move to cool after 30 days, delete after 365 days
  rule {
    name    = "bronze-cool-after-30-days"
    enabled = true

    filters {
      prefix_match = ["bronze/"]
      blob_types   = ["blockBlob"]
    }

    actions {
      base_blob {
        tier_to_cool_after_days_since_modification_greater_than = 30
      }
    }
  }

  rule {
    name    = "bronze-delete-after-365-days"
    enabled = true

    filters {
      prefix_match = ["bronze/"]
      blob_types   = ["blockBlob"]
    }

    actions {
      base_blob {
        delete_after_days_since_modification_greater_than = 365
      }
    }
  }

  # Silver layer: move to cool after 90 days
  rule {
    name    = "silver-cool-after-90-days"
    enabled = true

    filters {
      prefix_match = ["silver/"]
      blob_types   = ["blockBlob"]
    }

    actions {
      base_blob {
        tier_to_cool_after_days_since_modification_greater_than = 90
      }
    }
  }
}

# -----------------------------------------------------------------------------
# Network Rules
# -----------------------------------------------------------------------------

resource "azurerm_storage_account_network_rules" "data_lake" {
  storage_account_id = azurerm_storage_account.data_lake.id

  default_action             = "Deny"
  bypass                     = ["AzureServices"]
  virtual_network_subnet_ids = var.allowed_subnet_ids
}

# -----------------------------------------------------------------------------
# Private Endpoint (DFS)
# -----------------------------------------------------------------------------

resource "azurerm_private_endpoint" "dfs" {
  count = var.private_endpoint_subnet_id != "" ? 1 : 0

  name                = "${local.name_prefix}-pe-dfs"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "${local.name_prefix}-psc-dfs"
    private_connection_resource_id = azurerm_storage_account.data_lake.id
    is_manual_connection           = false
    subresource_names              = ["dfs"]
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_id != "" ? [1] : []

    content {
      name                 = "dfs-dns-zone-group"
      private_dns_zone_ids = [var.private_dns_zone_id]
    }
  }

  tags = local.tags
}
