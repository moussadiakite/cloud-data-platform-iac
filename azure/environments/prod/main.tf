# -----------------------------------------------------------------------------
# Terraform Configuration
# -----------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.30"
    }
  }
}

# -----------------------------------------------------------------------------
# Providers
# -----------------------------------------------------------------------------

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
  }
}

provider "databricks" {
  azure_workspace_resource_id = module.databricks_workspace.workspace_id
}

# -----------------------------------------------------------------------------
# Locals
# -----------------------------------------------------------------------------

locals {
  environment = "prod"

  tags = {
    project     = "cloud-data-platform"
    environment = "prod"
    owner       = "data-engineering"
    managed_by  = "terraform"
  }
}

# -----------------------------------------------------------------------------
# Resource Group
# -----------------------------------------------------------------------------

resource "azurerm_resource_group" "main" {
  name     = "rg-${var.project_name}-${local.environment}"
  location = var.location

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Module: Networking
# -----------------------------------------------------------------------------

module "networking" {
  source = "../../modules/networking"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = local.environment

  vnet_cidr = "10.20.0.0/16"

  subnet_cidrs = {
    databricks_public  = "10.20.1.0/24"
    databricks_private = "10.20.2.0/24"
    container_apps     = "10.20.3.0/24"
    private_endpoints  = "10.20.4.0/24"
  }

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Module: Data Lake
# -----------------------------------------------------------------------------

module "data_lake" {
  source = "../../modules/data_lake"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = local.environment

  replication_type = "GRS"

  allowed_subnet_ids = [
    module.networking.subnet_ids["databricks-public"],
    module.networking.subnet_ids["databricks-private"],
    module.networking.subnet_ids["container-apps"],
  ]

  private_endpoint_subnet_id = module.networking.subnet_ids["private-endpoints"]
  private_dns_zone_id        = module.networking.private_dns_zone_ids["dfs"]

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Module: Databricks Workspace
# -----------------------------------------------------------------------------

module "databricks_workspace" {
  source = "../../modules/databricks_workspace"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = local.environment

  sku           = "premium"
  no_public_ip  = true

  vnet_id             = module.networking.vnet_id
  public_subnet_name  = "${var.project_name}-${local.environment}-snet-databricks-public"
  private_subnet_name = "${var.project_name}-${local.environment}-snet-databricks-private"

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Module: Container Apps
# -----------------------------------------------------------------------------

module "container_apps" {
  source = "../../modules/container_apps"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = local.environment

  subnet_id = module.networking.subnet_ids["container-apps"]

  container_apps = [
    {
      name         = "dashboard"
      image        = "mcr.microsoft.com/azuredocs/containerapps-helloworld:latest"
      cpu          = 1.0
      memory       = "2Gi"
      target_port  = 8501
      min_replicas = 1
      max_replicas = 5
      env_vars     = {}
    }
  ]

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Module: Monitoring
# -----------------------------------------------------------------------------

module "monitoring" {
  source = "../../modules/monitoring"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = local.environment

  alert_email    = var.alert_email
  monthly_budget = 2000

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Module: IAM
# -----------------------------------------------------------------------------

module "iam" {
  source = "../../modules/iam"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = var.project_name
  environment         = local.environment

  data_lake_id            = module.data_lake.storage_account_id
  databricks_workspace_id = module.databricks_workspace.workspace_id

  tags = local.tags
}
