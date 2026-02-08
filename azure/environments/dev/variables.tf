# -----------------------------------------------------------------------------
# Variables
# -----------------------------------------------------------------------------

variable "location" {
  type        = string
  description = "The Azure region where all resources will be deployed."
  default     = "westeurope"
}

variable "project_name" {
  type        = string
  description = "The project name used as a prefix in resource naming across all modules."
  default     = "cdp"
}

variable "alert_email" {
  type        = string
  description = "Email address for monitoring alert notifications. Must be a valid email."
  sensitive   = true
}
