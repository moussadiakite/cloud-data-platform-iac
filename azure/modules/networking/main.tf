/**
 * # Azure Networking Module
 *
 * This module provisions the core networking infrastructure for the
 * cloud data platform on Azure, including:
 *
 * - A Virtual Network (VNet) with configurable CIDR
 * - Four subnets: databricks-public, databricks-private, container-apps,
 *   and private-endpoints
 * - Databricks subnet delegations to Microsoft.Databricks/workspaces
 * - Network Security Groups (NSGs) with deny-all-inbound default, VNet
 *   internal allow, and HTTPS outbound allow rules
 * - NSG-to-subnet associations
 * - Private DNS zones for Azure Private Link services (blob, dfs, databricks)
 *
 * ## Usage
 *
 * ```hcl
 * module "networking" {
 *   source = "./modules/networking"
 *
 *   resource_group_name = azurerm_resource_group.main.name
 *   location            = azurerm_resource_group.main.location
 *   project_name        = "myproject"
 *   environment         = "dev"
 *
 *   vnet_cidr = "10.0.0.0/16"
 *
 *   subnet_cidrs = {
 *     databricks_public    = "10.0.1.0/24"
 *     databricks_private   = "10.0.2.0/24"
 *     container_apps       = "10.0.3.0/24"
 *     private_endpoints    = "10.0.4.0/24"
 *   }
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

  default_tags = {
    Module      = "networking"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }

  tags = merge(local.default_tags, var.tags)

  # Map of subnet key -> configuration for iteration
  subnets = {
    databricks-public = {
      cidr = var.subnet_cidrs.databricks_public
      delegation = {
        name = "databricks-delegation"
        service_delegation = {
          name = "Microsoft.Databricks/workspaces"
          actions = [
            "Microsoft.Network/virtualNetworks/subnets/join/action",
            "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
            "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action",
          ]
        }
      }
    }
    databricks-private = {
      cidr = var.subnet_cidrs.databricks_private
      delegation = {
        name = "databricks-delegation"
        service_delegation = {
          name = "Microsoft.Databricks/workspaces"
          actions = [
            "Microsoft.Network/virtualNetworks/subnets/join/action",
            "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
            "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action",
          ]
        }
      }
    }
    container-apps = {
      cidr       = var.subnet_cidrs.container_apps
      delegation = null
    }
    private-endpoints = {
      cidr       = var.subnet_cidrs.private_endpoints
      delegation = null
    }
  }

  # Private DNS zones for Private Link services
  private_dns_zones = {
    blob       = "privatelink.blob.core.windows.net"
    dfs        = "privatelink.dfs.core.windows.net"
    databricks = "privatelink.azuredatabricks.net"
  }
}

# -----------------------------------------------------------------------------
# Virtual Network
# -----------------------------------------------------------------------------

resource "azurerm_virtual_network" "main" {
  name                = "${local.name_prefix}-vnet"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.vnet_cidr]

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Subnets
# -----------------------------------------------------------------------------

resource "azurerm_subnet" "main" {
  for_each = local.subnets

  name                 = "${local.name_prefix}-snet-${each.key}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [each.value.cidr]

  dynamic "delegation" {
    for_each = each.value.delegation != null ? [each.value.delegation] : []

    content {
      name = delegation.value.name

      service_delegation {
        name    = delegation.value.service_delegation.name
        actions = delegation.value.service_delegation.actions
      }
    }
  }
}

# -----------------------------------------------------------------------------
# Network Security Groups
# -----------------------------------------------------------------------------

resource "azurerm_network_security_group" "main" {
  for_each = local.subnets

  name                = "${local.name_prefix}-nsg-${each.key}"
  location            = var.location
  resource_group_name = var.resource_group_name

  tags = local.tags
}

# --- NSG Rules: Deny all inbound by default ---

resource "azurerm_network_security_rule" "deny_all_inbound" {
  for_each = local.subnets

  name                        = "DenyAllInbound"
  priority                    = 4096
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.main[each.key].name
}

# --- NSG Rules: Allow VNet internal traffic ---

resource "azurerm_network_security_rule" "allow_vnet_inbound" {
  for_each = local.subnets

  name                        = "AllowVNetInbound"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "VirtualNetwork"
  destination_address_prefix  = "VirtualNetwork"
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.main[each.key].name
}

# --- NSG Rules: Allow HTTPS outbound ---

resource "azurerm_network_security_rule" "allow_https_outbound" {
  for_each = local.subnets

  name                        = "AllowHttpsOutbound"
  priority                    = 100
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.main[each.key].name
}

# --- NSG-to-Subnet Associations ---

resource "azurerm_subnet_network_security_group_association" "main" {
  for_each = local.subnets

  subnet_id                 = azurerm_subnet.main[each.key].id
  network_security_group_id = azurerm_network_security_group.main[each.key].id
}

# -----------------------------------------------------------------------------
# Private DNS Zones
# -----------------------------------------------------------------------------

resource "azurerm_private_dns_zone" "main" {
  for_each = local.private_dns_zones

  name                = each.value
  resource_group_name = var.resource_group_name

  tags = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "main" {
  for_each = local.private_dns_zones

  name                  = "${local.name_prefix}-dnslink-${each.key}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.main[each.key].name
  virtual_network_id    = azurerm_virtual_network.main.id
  registration_enabled  = false

  tags = local.tags
}
