###############################################################################
# AWS Monitoring Module - Input Variables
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

variable "alert_email" {
  type        = string
  description = "Email address to receive SNS alert notifications. Must confirm the subscription to begin receiving alerts."

  validation {
    condition     = can(regex("^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$", var.alert_email))
    error_message = "A valid email address is required."
  }
}

# -----------------------------------------------------------------------------
# Optional Variables
# -----------------------------------------------------------------------------

variable "lambda_function_names" {
  type        = list(string)
  description = "List of Lambda function names to monitor. Used for dashboard widgets and metric alarms."
  default     = []
}

variable "s3_bucket_names" {
  type        = list(string)
  description = "List of S3 bucket names to monitor. Used for dashboard widgets and 4xx error alarms."
  default     = []
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of a KMS key for SNS topic encryption. If empty, the default AWS-managed SNS key (alias/aws/sns) is used."
  default     = ""
}

variable "tags" {
  type        = map(string)
  description = "Additional tags to apply to all resources created by this module. Merged with default module tags."
  default     = {}
}
