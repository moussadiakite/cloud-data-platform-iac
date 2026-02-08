###############################################################################
# Glue Catalog Module - Input Variables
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

variable "s3_bucket_arns" {
  type        = list(string)
  description = "ARNs of the S3 data lake buckets. Used in the Glue crawler IAM policy to grant read access."
}

variable "s3_bucket_paths" {
  type        = map(string)
  description = "Map of data lake layer name to its S3 path (e.g., {\"bronze\" = \"s3://my-bucket/bronze/\"}). One crawler is created per entry."
}

# -----------------------------------------------------------------------------
# Optional Variables
# -----------------------------------------------------------------------------

variable "layers" {
  type        = list(string)
  description = "List of data lake layer names. Each layer gets its own Glue Catalog database and crawler following the medallion architecture pattern."
  default     = ["bronze", "silver", "gold"]
}

variable "crawler_schedule" {
  type        = string
  description = "Cron expression for the Glue crawler schedule. Defaults to daily at 1:00 AM UTC."
  default     = "cron(0 1 * * ? *)"
}

variable "classifiers" {
  type        = list(string)
  description = "List of custom Glue classifier names to associate with the crawlers."
  default     = []
}

variable "tags" {
  type        = map(string)
  description = "Additional tags to apply to all resources created by this module. Merged with default module tags."
  default     = {}
}
