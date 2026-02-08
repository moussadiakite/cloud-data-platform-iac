###############################################################################
# Lambda Ingestion Module - Input Variables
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

variable "lambda_zip_path" {
  type        = string
  description = "Path to the Lambda deployment package (ZIP file)."
}

variable "target_bucket_arn" {
  type        = string
  description = "ARN of the S3 bucket where ingested data will be written. Used in the Lambda IAM policy."
}

# -----------------------------------------------------------------------------
# Optional Variables
# -----------------------------------------------------------------------------

variable "handler" {
  type        = string
  description = "The entrypoint for the Lambda function (module.function)."
  default     = "handler.lambda_handler"
}

variable "runtime" {
  type        = string
  description = "Lambda runtime identifier. Must be a Python 3.x runtime."
  default     = "python3.11"

  validation {
    condition     = can(regex("^python3\\.\\d+$", var.runtime))
    error_message = "runtime must be a valid Python 3.x runtime (e.g., python3.11, python3.12)."
  }
}

variable "memory_size" {
  type        = number
  description = "Amount of memory (in MB) allocated to the Lambda function."
  default     = 256

  validation {
    condition     = var.memory_size >= 128 && var.memory_size <= 3008
    error_message = "memory_size must be between 128 and 3008 MB."
  }
}

variable "timeout" {
  type        = number
  description = "Maximum execution time (in seconds) for the Lambda function."
  default     = 300

  validation {
    condition     = var.timeout >= 1 && var.timeout <= 900
    error_message = "timeout must be between 1 and 900 seconds."
  }
}

variable "schedule_expression" {
  type        = string
  description = "EventBridge schedule expression for triggering the Lambda (e.g., 'rate(1 hour)' or 'cron(0 12 * * ? *)')."
  default     = "rate(1 hour)"
}

variable "lambda_env_vars" {
  type        = map(string)
  description = "Environment variables to set on the Lambda function."
  default     = {}
}

variable "subnet_ids" {
  type        = list(string)
  description = "List of VPC subnet IDs for the Lambda function. Required together with security_group_ids for VPC placement."
  default     = []
}

variable "security_group_ids" {
  type        = list(string)
  description = "List of VPC security group IDs for the Lambda function. Required together with subnet_ids for VPC placement."
  default     = []
}

variable "lambda_layers" {
  type        = list(string)
  description = "List of Lambda layer ARNs to attach to the function."
  default     = []
}

variable "log_retention_in_days" {
  type        = number
  description = "Number of days to retain Lambda CloudWatch log events."
  default     = 14
}

variable "sqs_source_arn" {
  type        = string
  description = "ARN of an SQS queue to use as an event source for the Lambda function. Leave empty to disable."
  default     = ""
}

variable "tags" {
  type        = map(string)
  description = "Additional tags to apply to all resources created by this module. Merged with default module tags."
  default     = {}
}
