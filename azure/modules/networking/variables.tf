# -----------------------------------------------------------------------------
# Required Variables
# -----------------------------------------------------------------------------

variable "resource_group_name" {
  type        = string
  description = "The name of the Azure resource group in which to create networking resources."
}

variable "location" {
  type        = string
  description = "The Azure region where networking resources will be deployed (e.g. eastus, westeurope)."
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

variable "vnet_cidr" {
  type        = string
  description = "The address space (CIDR block) for the virtual network."
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vnet_cidr, 0))
    error_message = "vnet_cidr must be a valid CIDR block (e.g. 10.0.0.0/16)."
  }
}

variable "subnet_cidrs" {
  type = object({
    databricks_public  = string
    databricks_private = string
    container_apps     = string
    private_endpoints  = string
  })
  description = "CIDR blocks for each subnet. All values must be valid CIDR notation and fall within the VNet address space."

  default = {
    databricks_public  = "10.0.1.0/24"
    databricks_private = "10.0.2.0/24"
    container_apps     = "10.0.3.0/24"
    private_endpoints  = "10.0.4.0/24"
  }

  validation {
    condition     = can(cidrhost(var.subnet_cidrs.databricks_public, 0))
    error_message = "subnet_cidrs.databricks_public must be a valid CIDR block."
  }

  validation {
    condition     = can(cidrhost(var.subnet_cidrs.databricks_private, 0))
    error_message = "subnet_cidrs.databricks_private must be a valid CIDR block."
  }

  validation {
    condition     = can(cidrhost(var.subnet_cidrs.container_apps, 0))
    error_message = "subnet_cidrs.container_apps must be a valid CIDR block."
  }

  validation {
    condition     = can(cidrhost(var.subnet_cidrs.private_endpoints, 0))
    error_message = "subnet_cidrs.private_endpoints must be a valid CIDR block."
  }
}

variable "tags" {
  type        = map(string)
  description = "A map of additional tags to apply to all networking resources. These are merged with default module tags."
  default     = {}
}
