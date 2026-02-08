###############################################################################
# Cloud Data Platform - Dev Environment Variables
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
