# -----------------------------------------------------------------------------
# Required Variables
# -----------------------------------------------------------------------------

variable "resource_group_name" {
  type        = string
  description = "The name of the Azure resource group in which to create Data Lake resources."
}

variable "location" {
  type        = string
  description = "The Azure region where Data Lake resources will be deployed (e.g. eastus, westeurope)."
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

# -----------------------------------------------------------------------------
# Optional Variables
# -----------------------------------------------------------------------------

variable "replication_type" {
  type        = string
  description = "The storage account replication type. Must be one of: LRS, GRS, ZRS, GZRS."
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "GRS", "ZRS", "GZRS"], var.replication_type)
    error_message = "replication_type must be one of: LRS, GRS, ZRS, GZRS."
  }
}

variable "containers" {
  type        = list(string)
  description = "List of Data Lake Gen2 filesystem (container) names to create. Follows the medallion architecture pattern."
  default     = ["bronze", "silver", "gold"]
}

variable "allowed_subnet_ids" {
  type        = list(string)
  description = "List of subnet resource IDs allowed to access the storage account through network rules."
  default     = []
}

variable "private_endpoint_subnet_id" {
  type        = string
  description = "The subnet resource ID in which to create the private endpoint for the DFS sub-resource. Leave empty to skip private endpoint creation."
  default     = ""
}

variable "private_dns_zone_id" {
  type        = string
  description = "The resource ID of the Private DNS Zone for privatelink.dfs.core.windows.net. Required when private_endpoint_subnet_id is set."
  default     = ""
}

variable "tags" {
  type        = map(string)
  description = "A map of additional tags to apply to all Data Lake resources. These are merged with default module tags."
  default     = {}
}
