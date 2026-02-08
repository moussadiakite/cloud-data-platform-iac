# ------------------------------------------------------------------------------
# Required Variables
# ------------------------------------------------------------------------------

variable "resource_group_name" {
  description = "Name of the Azure resource group where monitoring resources will be deployed."
  type        = string

  validation {
    condition     = length(var.resource_group_name) > 0
    error_message = "Resource group name must not be empty."
  }
}

variable "location" {
  description = "Azure region for monitoring resources."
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

variable "alert_email" {
  description = "Email address for alert notifications."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$", var.alert_email))
    error_message = "A valid email address is required."
  }
}

# ------------------------------------------------------------------------------
# Optional Variables
# ------------------------------------------------------------------------------

variable "log_analytics_sku" {
  description = "SKU for the Log Analytics Workspace."
  type        = string
  default     = "PerGB2018"

  validation {
    condition     = contains(["Free", "PerNode", "Premium", "Standard", "Standalone", "Unlimited", "CapacityReservation", "PerGB2018"], var.log_analytics_sku)
    error_message = "Log Analytics SKU must be a valid Azure SKU."
  }
}

variable "log_retention_days" {
  description = "Number of days to retain logs in Log Analytics (30-730)."
  type        = number
  default     = 90

  validation {
    condition     = var.log_retention_days >= 30 && var.log_retention_days <= 730
    error_message = "Log retention days must be between 30 and 730."
  }
}

variable "monthly_budget" {
  description = "Monthly cost budget in the billing currency for the resource group."
  type        = number
  default     = 1000

  validation {
    condition     = var.monthly_budget > 0
    error_message = "Monthly budget must be a positive number."
  }
}

variable "alert_sms" {
  description = "Optional SMS receiver for alerts. Provide country_code and phone_number."
  type = object({
    country_code = string
    phone_number = string
  })
  default = null
}

variable "tags" {
  description = "Additional tags to apply to all resources in this module."
  type        = map(string)
  default     = {}
}
