# ------------------------------------------------------------------------------
# Required Variables
# ------------------------------------------------------------------------------

variable "resource_group_name" {
  description = "Name of the Azure resource group where IAM resources will be deployed."
  type        = string

  validation {
    condition     = length(var.resource_group_name) > 0
    error_message = "Resource group name must not be empty."
  }
}

variable "location" {
  description = "Azure region for the managed identity resource."
  type        = string

  validation {
    condition     = length(var.location) > 0
    error_message = "Location must not be empty."
  }
}

variable "project_name" {
  description = "Project name used for resource naming and tagging."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{2,24}$", var.project_name))
    error_message = "Project name must be 2-24 characters, lowercase alphanumeric and hyphens only."
  }
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)."
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

# ------------------------------------------------------------------------------
# Optional Variables
# ------------------------------------------------------------------------------

variable "role_assignments" {
  description = "List of custom role assignments to create. Each object specifies a principal, role, and scope."
  type = list(object({
    principal_id         = string
    role_definition_name = string
    scope                = string
  }))
  default = []
}

variable "data_lake_id" {
  description = "Resource ID of the data lake storage account. When provided, the managed identity receives Storage Blob Data Contributor on this scope."
  type        = string
  default     = ""
}

variable "databricks_workspace_id" {
  description = "Resource ID of the Databricks workspace. When provided, the managed identity receives Contributor on this scope."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Additional tags to apply to all resources in this module."
  type        = map(string)
  default     = {}
}
