variable "project_name" {
  description = "Name of the project, used as a prefix for all IAM resource names"
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,28}[a-z0-9]$", var.project_name))
    error_message = "Project name must be 3-30 characters, start with a letter, end with a letter or digit, and contain only lowercase letters, digits, and hyphens."
  }
}

variable "environment" {
  description = "Deployment environment (dev, staging, or prod)"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

variable "trusted_role_arns" {
  description = "List of IAM ARNs (roles, users, or accounts) allowed to assume the data engineer role"
  type        = list(string)
  default     = []
}

variable "s3_bucket_arns" {
  description = "List of S3 bucket ARNs for the data lake that IAM policies will grant access to"
  type        = list(string)
  default     = []
}

variable "glue_database_arns" {
  description = "List of Glue catalog database ARNs for scoped table and partition access"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Additional tags to apply to all IAM resources created by this module"
  type        = map(string)
  default     = {}
}
