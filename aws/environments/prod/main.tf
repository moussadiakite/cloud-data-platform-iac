###############################################################################
# Cloud Data Platform - Prod Environment
###############################################################################

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.30"
    }
  }
}

# -----------------------------------------------------------------------------
# Provider Configuration
# -----------------------------------------------------------------------------

provider "aws" {
  region = var.region

  default_tags {
    tags = local.common_tags
  }
}

# -----------------------------------------------------------------------------
# Local Values
# -----------------------------------------------------------------------------

locals {
  environment = "prod"

  common_tags = {
    Project     = var.project_name
    Environment = local.environment
    ManagedBy   = "terraform"
    Repository  = "cloud-data-platform-iac"
  }
}

# -----------------------------------------------------------------------------
# Module: Networking
# -----------------------------------------------------------------------------

module "networking" {
  source = "../../modules/networking"

  project_name = var.project_name
  environment  = local.environment
  vpc_cidr     = "10.1.0.0/16"

  tags = local.common_tags
}

# -----------------------------------------------------------------------------
# Module: S3 Data Lake
# -----------------------------------------------------------------------------

module "s3_data_lake" {
  source = "../../modules/s3_data_lake"

  project_name  = var.project_name
  environment   = local.environment
  force_destroy = false
  kms_key_arn   = var.kms_key_arn

  tags = local.common_tags
}

# -----------------------------------------------------------------------------
# Module: Glue Catalog
# -----------------------------------------------------------------------------

module "glue_catalog" {
  source = "../../modules/glue_catalog"

  project_name = var.project_name
  environment  = local.environment

  s3_bucket_arns = values(module.s3_data_lake.bucket_arns)
  s3_bucket_paths = {
    for layer, name in module.s3_data_lake.bucket_names :
    layer => "s3://${name}/"
  }

  tags = local.common_tags
}

# -----------------------------------------------------------------------------
# Module: Lambda Ingestion
# -----------------------------------------------------------------------------

module "lambda_ingestion" {
  source = "../../modules/lambda_ingestion"

  project_name   = var.project_name
  environment    = local.environment
  lambda_zip_path = var.lambda_zip_path

  target_bucket_arn  = module.s3_data_lake.bucket_arns["bronze"]
  subnet_ids         = module.networking.private_subnet_ids
  security_group_ids = [module.networking.lambda_security_group_id]

  memory_size = 512
  timeout     = 600

  tags = local.common_tags
}

# -----------------------------------------------------------------------------
# Module: Monitoring
# -----------------------------------------------------------------------------

module "monitoring" {
  source = "../../modules/monitoring"

  project_name = var.project_name
  environment  = local.environment
  alert_email  = var.alert_email
  kms_key_arn  = var.kms_key_arn

  lambda_function_names = [module.lambda_ingestion.lambda_function_name]
  s3_bucket_names       = values(module.s3_data_lake.bucket_names)

  tags = local.common_tags
}

# -----------------------------------------------------------------------------
# Module: IAM
# -----------------------------------------------------------------------------

module "iam" {
  source = "../../modules/iam"

  project_name      = var.project_name
  environment       = local.environment
  trusted_role_arns = var.trusted_role_arns

  s3_bucket_arns     = values(module.s3_data_lake.bucket_arns)
  glue_database_arns = values(module.glue_catalog.database_arns)

  tags = local.common_tags
}
