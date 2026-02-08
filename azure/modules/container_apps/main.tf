/**
 * # Azure Container Apps Module
 *
 * This module provisions Azure Container Apps infrastructure for the
 * cloud data platform, including:
 *
 * - A Log Analytics workspace for Container Apps diagnostics
 * - A Container App Environment linked to a VNet subnet
 * - One or more Container Apps with configurable images, scaling,
 *   ingress, and environment variables
 *
 * Each container app supports:
 * - Single-revision mode with configurable CPU/memory
 * - Auto-scaling with min/max replica counts
 * - External or internal ingress with automatic transport detection
 * - Environment variables passed as secrets
 *
 * ## Usage
 *
 * ```hcl
 * module "container_apps" {
 *   source = "./modules/container_apps"
 *
 *   resource_group_name = azurerm_resource_group.main.name
 *   location            = azurerm_resource_group.main.location
 *   project_name        = "myproject"
 *   environment         = "dev"
 *   subnet_id           = module.networking.subnet_ids["container-apps"]
 *
 *   container_apps = [
 *     {
 *       name         = "dashboard"
 *       image        = "mcr.microsoft.com/azuredocs/containerapps-helloworld:latest"
 *       cpu          = 0.5
 *       memory       = "1Gi"
 *       target_port  = 8501
 *       min_replicas = 0
 *       max_replicas = 3
 *       env_vars     = { ENV = "dev" }
 *     }
 *   ]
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
    Module      = "container_apps"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }

  tags = merge(local.default_tags, var.tags)

  # Convert the list of container apps to a map keyed by name for for_each
  container_apps_map = { for app in var.container_apps : app.name => app }
}

# -----------------------------------------------------------------------------
# Log Analytics Workspace
# -----------------------------------------------------------------------------

resource "azurerm_log_analytics_workspace" "main" {
  name                = "${local.name_prefix}-law-cae"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_analytics_retention_days

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Container App Environment
# -----------------------------------------------------------------------------

resource "azurerm_container_app_environment" "main" {
  name                       = "${local.name_prefix}-cae"
  location                   = var.location
  resource_group_name        = var.resource_group_name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
  infrastructure_subnet_id   = var.subnet_id

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Container Apps
# -----------------------------------------------------------------------------

resource "azurerm_container_app" "main" {
  for_each = local.container_apps_map

  name                         = "${local.name_prefix}-ca-${each.key}"
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"

  template {
    min_replicas = each.value.min_replicas
    max_replicas = each.value.max_replicas

    container {
      name   = each.key
      image  = each.value.image
      cpu    = each.value.cpu
      memory = each.value.memory

      dynamic "env" {
        for_each = each.value.env_vars

        content {
          name        = env.key
          secret_name = lower(replace(env.key, "_", "-"))
        }
      }
    }
  }

  ingress {
    target_port      = each.value.target_port
    external_enabled = true
    transport        = "auto"

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  dynamic "secret" {
    for_each = each.value.env_vars

    content {
      name  = lower(replace(secret.key, "_", "-"))
      value = secret.value
    }
  }

  tags = local.tags
}
