###############################################################################
# S3 Data Lake Module - Input Variables
###############################################################################

# -----------------------------------------------------------------------------
# Required Variables
# -----------------------------------------------------------------------------

variable "project_name" {
  type        = string
  description = "Name of the project. Used as a prefix for all resource names."

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]+$", var.project_name)) && length(var.project_name) <= 24
    error_message = "project_name must contain only alphanumeric characters and hyphens, and be at most 24 characters long."
  }
}

variable "environment" {
  type        = string
  description = "Deployment environment. Must be one of: dev, staging, prod."

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

# -----------------------------------------------------------------------------
# Optional Variables
# -----------------------------------------------------------------------------

variable "layers" {
  type        = list(string)
  description = "List of data lake layer names. Each layer gets its own S3 bucket following the medallion architecture pattern."
  default     = ["bronze", "silver", "gold"]
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of a KMS key for SSE-KMS encryption. When empty (default), buckets use SSE-S3 (AES256)."
  default     = ""
}

variable "force_destroy" {
  type        = bool
  description = "Allow bucket deletion with objects -- use only in dev."
  default     = false
}

variable "tags" {
  type        = map(string)
  description = "Additional tags to apply to all resources created by this module. Merged with default module tags."
  default     = {}
}
