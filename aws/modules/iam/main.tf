/**
 * # AWS IAM Module
 *
 * Terraform module for managing IAM roles and policies for the cloud data platform.
 *
 * This module creates:
 * - A data engineer IAM role with least-privilege S3 and Glue access
 * - A Glue service role for ETL job execution
 * - A Lambda execution role for ingestion functions
 * - Scoped IAM policies for S3 data lake and Glue catalog access
 *
 * ## Usage
 *
 * ```hcl
 * module "iam" {
 *   source = "./modules/iam"
 *
 *   project_name      = "my-data-platform"
 *   environment       = "dev"
 *   trusted_role_arns = ["arn:aws:iam::123456789012:root"]
 *   s3_bucket_arns    = [module.s3_data_lake.bucket_arn]
 *   glue_database_arns = [module.glue_catalog.database_arn]
 *
 *   tags = {
 *     Team = "DataEngineering"
 *   }
 * }
 * ```
 */

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  default_tags = {
    Module      = "iam"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }

  tags = merge(local.default_tags, var.tags)
}

# -----------------------------------------------------------------------------
# Data Sources
# -----------------------------------------------------------------------------

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "data_engineer_assume_role" {
  statement {
    sid     = "AllowTrustedRoleAssume"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = length(var.trusted_role_arns) > 0 ? var.trusted_role_arns : [data.aws_caller_identity.current.arn]
    }

    condition {
      test     = "Bool"
      variable = "aws:MultiFactorAuthPresent"
      values   = ["true"]
    }
  }
}

data "aws_iam_policy_document" "glue_service_assume_role" {
  statement {
    sid     = "AllowGlueServiceAssume"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["glue.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    sid     = "AllowLambdaServiceAssume"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

# -----------------------------------------------------------------------------
# S3 Data Lake Access Policy
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "s3_data_lake_access" {
  statement {
    sid    = "AllowS3ObjectAccess"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:ListBucket",
    ]

    resources = concat(
      var.s3_bucket_arns,
      [for arn in var.s3_bucket_arns : "${arn}/*"],
    )
  }

  statement {
    sid    = "AllowS3BucketLocation"
    effect = "Allow"

    actions = [
      "s3:GetBucketLocation",
    ]

    resources = var.s3_bucket_arns
  }
}

resource "aws_iam_policy" "s3_data_lake_access" {
  name        = "${local.name_prefix}-s3-data-lake-access"
  description = "Least-privilege S3 access policy for the data lake buckets"
  policy      = data.aws_iam_policy_document.s3_data_lake_access.json

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Glue Access Policy
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "glue_access" {
  statement {
    sid    = "AllowGlueReadAccess"
    effect = "Allow"

    actions = [
      "glue:GetDatabase",
      "glue:GetTable",
      "glue:GetPartitions",
      "glue:BatchGetPartition",
    ]

    resources = concat(
      var.glue_database_arns,
      [for arn in var.glue_database_arns : "${arn}/*"],
    )
  }

  statement {
    sid    = "AllowGlueTableManagement"
    effect = "Allow"

    actions = [
      "glue:CreateTable",
      "glue:UpdateTable",
      "glue:DeleteTable",
    ]

    resources = concat(
      var.glue_database_arns,
      [for arn in var.glue_database_arns : "${arn}/*"],
    )
  }
}

resource "aws_iam_policy" "glue_access" {
  name        = "${local.name_prefix}-glue-access"
  description = "Scoped Glue catalog access policy for database and table operations"
  policy      = data.aws_iam_policy_document.glue_access.json

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Data Engineer Role
# -----------------------------------------------------------------------------

resource "aws_iam_role" "data_engineer" {
  name                 = "${local.name_prefix}-data-engineer"
  description          = "IAM role for data engineering tasks with scoped S3 and Glue access"
  assume_role_policy   = data.aws_iam_policy_document.data_engineer_assume_role.json
  max_session_duration = 3600

  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "data_engineer_s3" {
  role       = aws_iam_role.data_engineer.name
  policy_arn = aws_iam_policy.s3_data_lake_access.arn
}

resource "aws_iam_role_policy_attachment" "data_engineer_glue" {
  role       = aws_iam_role.data_engineer.name
  policy_arn = aws_iam_policy.glue_access.arn
}

# -----------------------------------------------------------------------------
# Glue Service Role
# -----------------------------------------------------------------------------

resource "aws_iam_role" "glue_service_role" {
  name               = "${local.name_prefix}-glue-service"
  description        = "Service role for AWS Glue ETL job execution"
  assume_role_policy = data.aws_iam_policy_document.glue_service_assume_role.json

  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "glue_service_managed_policy" {
  role       = aws_iam_role.glue_service_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_role_policy_attachment" "glue_service_s3" {
  role       = aws_iam_role.glue_service_role.name
  policy_arn = aws_iam_policy.s3_data_lake_access.arn
}

# -----------------------------------------------------------------------------
# Lambda Execution Role
# -----------------------------------------------------------------------------

resource "aws_iam_role" "lambda_execution_role" {
  name               = "${local.name_prefix}-lambda-execution"
  description        = "Execution role for Lambda ingestion functions"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = local.tags
}

data "aws_iam_policy_document" "lambda_cloudwatch_logs" {
  statement {
    sid    = "AllowCloudWatchLogs"
    effect = "Allow"

    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]

    resources = [
      "arn:aws:logs:*:${data.aws_caller_identity.current.account_id}:log-group:/aws/lambda/${local.name_prefix}-*:*",
    ]
  }
}

resource "aws_iam_role_policy" "lambda_cloudwatch_logs" {
  name   = "${local.name_prefix}-lambda-cloudwatch-logs"
  role   = aws_iam_role.lambda_execution_role.id
  policy = data.aws_iam_policy_document.lambda_cloudwatch_logs.json
}

resource "aws_iam_role_policy_attachment" "lambda_s3" {
  role       = aws_iam_role.lambda_execution_role.name
  policy_arn = aws_iam_policy.s3_data_lake_access.arn
}
