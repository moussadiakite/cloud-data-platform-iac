# -----------------------------------------------------------------------------
# Required Variables
# -----------------------------------------------------------------------------

variable "resource_group_name" {
  type        = string
  description = "The name of the Azure resource group in which to create Container Apps resources."
}

variable "location" {
  type        = string
  description = "The Azure region where Container Apps resources will be deployed (e.g. eastus, westeurope)."
}

variable "project_name" {
  type        = string
  description = "The project name used as a prefix in resource naming. Must be alphanumeric with hyphens only, max 24 characters."

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]+$", var.project_name)) && length(var.project_name) <= 24
    error_message = "project_name must contain only alphanumeric characters and hyphens, and be at most 24 characters long."
  }
}

variable "environment" {
  type        = string
  description = "The deployment environment. Must be one of: dev, staging, prod."

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "subnet_id" {
  type        = string
  description = "The resource ID of the subnet to use for the Container Apps environment infrastructure."
}

# -----------------------------------------------------------------------------
# Optional Variables
# -----------------------------------------------------------------------------

variable "container_apps" {
  type = list(object({
    name         = string
    image        = string
    cpu          = number
    memory       = string
    target_port  = number
    min_replicas = number
    max_replicas = number
    env_vars     = map(string)
  }))
  description = "A list of container app definitions. Each object specifies the app name, container image, resource allocation, port, scaling bounds, and environment variables."

  default = [
    {
      name         = "dashboard"
      image        = "mcr.microsoft.com/azuredocs/containerapps-helloworld:latest"
      cpu          = 0.5
      memory       = "1Gi"
      target_port  = 8501
      min_replicas = 0
      max_replicas = 3
      env_vars     = {}
    }
  ]
}

variable "log_analytics_retention_days" {
  type        = number
  description = "The number of days to retain logs in the Log Analytics workspace. Must be between 30 and 730."
  default     = 30

  validation {
    condition     = var.log_analytics_retention_days >= 30 && var.log_analytics_retention_days <= 730
    error_message = "log_analytics_retention_days must be between 30 and 730."
  }
}

variable "tags" {
  type        = map(string)
  description = "A map of additional tags to apply to all Container Apps resources. These are merged with default module tags."
  default     = {}
}
