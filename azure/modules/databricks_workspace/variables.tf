# -----------------------------------------------------------------------------
# Required Variables
# -----------------------------------------------------------------------------

variable "resource_group_name" {
  type        = string
  description = "The name of the Azure resource group in which to create the Databricks workspace."
}

variable "location" {
  type        = string
  description = "The Azure region where the Databricks workspace will be deployed (e.g. eastus, westeurope)."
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

variable "vnet_id" {
  type        = string
  description = "The resource ID of the Virtual Network for Databricks VNet injection."
}

variable "public_subnet_name" {
  type        = string
  description = "The name of the public subnet delegated to Databricks within the VNet."
}

variable "private_subnet_name" {
  type        = string
  description = "The name of the private subnet delegated to Databricks within the VNet."
}

# -----------------------------------------------------------------------------
# Optional Variables
# -----------------------------------------------------------------------------

variable "sku" {
  type        = string
  description = "The SKU tier for the Databricks workspace. Must be one of: standard, premium, trial."
  default     = "premium"

  validation {
    condition     = contains(["standard", "premium", "trial"], var.sku)
    error_message = "sku must be one of: standard, premium, trial."
  }
}

variable "no_public_ip" {
  type        = bool
  description = "Whether to enable secure cluster connectivity (no public IPs on cluster nodes). Recommended for production workloads."
  default     = true
}

variable "key_vault_id" {
  type        = string
  description = "The resource ID of the Azure Key Vault to back the Databricks secret scope. Leave empty to skip secret scope creation."
  default     = ""
}

variable "key_vault_dns_name" {
  type        = string
  description = "The DNS name (vault URI) of the Azure Key Vault for the secret scope. Required when key_vault_id is set."
  default     = ""
}

variable "managed_resource_group_name" {
  type        = string
  description = "The name of the managed resource group for Databricks infrastructure. If empty, a default name is generated."
  default     = ""
}

variable "tags" {
  type        = map(string)
  description = "A map of additional tags to apply to all Databricks resources. These are merged with default module tags."
  default     = {}
}
