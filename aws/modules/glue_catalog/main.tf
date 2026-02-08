/**
 * # AWS Glue Catalog Module
 *
 * This module provisions the AWS Glue Data Catalog layer for the cloud data
 * platform, including:
 *
 * - One Glue Catalog database per data lake layer (bronze, silver, gold by
 *   default), following the medallion architecture pattern
 * - An IAM role for Glue crawlers with the AWSGlueServiceRole managed policy
 *   and an inline policy granting S3 read access to the data lake buckets
 * - One Glue crawler per layer, configured to discover schemas on a daily
 *   schedule and update the corresponding catalog database
 *
 * ## Usage
 *
 * ```hcl
 * module "glue_catalog" {
 *   source = "./modules/glue_catalog"
 *
 *   project_name = "myproject"
 *   environment  = "dev"
 *
 *   s3_bucket_arns = values(module.s3_data_lake.bucket_arns)
 *
 *   s3_bucket_paths = {
 *     bronze = "s3://${module.s3_data_lake.bucket_names["bronze"]}/"
 *     silver = "s3://${module.s3_data_lake.bucket_names["silver"]}/"
 *     gold   = "s3://${module.s3_data_lake.bucket_names["gold"]}/"
 *   }
 *
 *   tags = {
 *     Team = "data-engineering"
 *   }
 * }
 * ```
 */

# -----------------------------------------------------------------------------
# Locals
# -----------------------------------------------------------------------------

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  tags = merge(var.tags, {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "glue_catalog"
  })
}

# -----------------------------------------------------------------------------
# Glue Catalog Databases (one per layer)
# -----------------------------------------------------------------------------

resource "aws_glue_catalog_database" "layer" {
  for_each = toset(var.layers)

  name = "${var.project_name}_${var.environment}_${each.value}"

  description = "Glue Catalog database for the ${each.value} layer of the ${var.project_name} data lake."

  tags = merge(local.tags, {
    Name  = "${local.name_prefix}-${each.value}-db"
    Layer = each.value
  })
}

# -----------------------------------------------------------------------------
# IAM Role for Glue Crawlers
# -----------------------------------------------------------------------------

resource "aws_iam_role" "glue_crawler" {
  name = "${local.name_prefix}-glue-crawler-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowGlueAssumeRole"
        Effect    = "Allow"
        Principal = { Service = "glue.amazonaws.com" }
        Action    = "sts:AssumeRole"
      },
    ]
  })

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-glue-crawler-role"
  })
}

# -----------------------------------------------------------------------------
# Attach AWSGlueServiceRole Managed Policy
# -----------------------------------------------------------------------------

resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue_crawler.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

# -----------------------------------------------------------------------------
# Inline Policy -- S3 Read Access to Data Lake Buckets
# -----------------------------------------------------------------------------

resource "aws_iam_role_policy" "glue_s3_read" {
  name = "${local.name_prefix}-glue-s3-read"
  role = aws_iam_role.glue_crawler.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowS3Read"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket",
        ]
        Resource = flatten([
          var.s3_bucket_arns,
          [for arn in var.s3_bucket_arns : "${arn}/*"],
        ])
      },
    ]
  })
}

# -----------------------------------------------------------------------------
# Glue Crawlers (one per layer)
# -----------------------------------------------------------------------------

resource "aws_glue_crawler" "layer" {
  for_each = toset(var.layers)

  name          = "${local.name_prefix}-${each.value}-crawler"
  database_name = aws_glue_catalog_database.layer[each.value].name
  role          = aws_iam_role.glue_crawler.arn
  schedule      = var.crawler_schedule
  classifiers   = var.classifiers

  s3_target {
    path = var.s3_bucket_paths[each.value]
  }

  schema_change_policy {
    update_behavior = "UPDATE_IN_DATABASE"
    delete_behavior = "LOG"
  }

  tags = merge(local.tags, {
    Name  = "${local.name_prefix}-${each.value}-crawler"
    Layer = each.value
  })
}
