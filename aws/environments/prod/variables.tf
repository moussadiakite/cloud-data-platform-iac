###############################################################################
# Cloud Data Platform - Prod Environment Variables
###############################################################################

variable "region" {
  description = "AWS region for all resources."
  type        = string
  default     = "eu-west-1"
}

variable "project_name" {
  description = "Name of the project. Used as a prefix for all resource names."
  type        = string
  default     = "cdp"
}

variable "alert_email" {
  description = "Email address to receive monitoring alert notifications."
  type        = string
  sensitive   = true
}

variable "lambda_zip_path" {
  description = "Path to the Lambda ingestion deployment package (ZIP file)."
  type        = string
  default     = "lambda/ingestion.zip"
}

variable "kms_key_arn" {
  description = "ARN of the KMS key for encrypting S3 buckets and SNS topics. Leave empty to use default AWS-managed keys."
  type        = string
  default     = ""
}

variable "trusted_role_arns" {
  description = "List of IAM ARNs allowed to assume the data engineer role for cross-account access."
  type        = list(string)
  default     = []
}
