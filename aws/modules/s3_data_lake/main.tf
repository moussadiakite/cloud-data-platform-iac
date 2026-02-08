/**
 * # AWS S3 Data Lake Module
 *
 * This module provisions a medallion-architecture S3 data lake for the cloud
 * data platform, including:
 *
 * - One S3 bucket per data layer (bronze, silver, gold by default), named with
 *   the AWS account ID for global uniqueness
 * - Bucket versioning enabled on all layers
 * - Server-side encryption (SSE-S3 by default, SSE-KMS when a key ARN is
 *   provided)
 * - Per-layer lifecycle policies: aggressive tiering and expiration on bronze,
 *   moderate tiering on silver, minimal tiering on gold
 * - Public access blocked on every bucket
 * - Bucket policies enforcing SSL-only (TLS) access
 *
 * ## Usage
 *
 * ```hcl
 * module "s3_data_lake" {
 *   source = "./modules/s3_data_lake"
 *
 *   project_name = "myproject"
 *   environment  = "dev"
 *
 *   kms_key_arn   = aws_kms_key.data_lake.arn   # optional
 *   force_destroy = true                         # dev only
 *
 *   tags = {
 *     Team = "data-engineering"
 *   }
 * }
 * ```
 */

# -----------------------------------------------------------------------------
# Data Sources
# -----------------------------------------------------------------------------

data "aws_caller_identity" "current" {}

# -----------------------------------------------------------------------------
# Locals
# -----------------------------------------------------------------------------

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  tags = merge(var.tags, {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "s3_data_lake"
  })

  # Per-layer lifecycle rules. Each layer key maps to a list of transitions
  # and an optional expiration (days). Layers not listed here get no lifecycle
  # configuration.
  lifecycle_rules = {
    bronze = {
      transitions = [
        { days = 30, storage_class = "STANDARD_IA" },
        { days = 90, storage_class = "GLACIER" },
      ]
      expiration_days = 365
    }
    silver = {
      transitions = [
        { days = 60, storage_class = "STANDARD_IA" },
        { days = 180, storage_class = "GLACIER" },
      ]
      expiration_days = null
    }
    gold = {
      transitions = [
        { days = 90, storage_class = "STANDARD_IA" },
      ]
      expiration_days = null
    }
  }
}

# -----------------------------------------------------------------------------
# S3 Buckets (one per layer)
# -----------------------------------------------------------------------------

resource "aws_s3_bucket" "layer" {
  for_each = toset(var.layers)

  bucket        = "${var.project_name}-${var.environment}-${each.value}-${data.aws_caller_identity.current.account_id}"
  force_destroy = var.force_destroy

  tags = merge(local.tags, {
    Name  = "${local.name_prefix}-${each.value}"
    Layer = each.value
  })
}

# -----------------------------------------------------------------------------
# Versioning
# -----------------------------------------------------------------------------

resource "aws_s3_bucket_versioning" "layer" {
  for_each = aws_s3_bucket.layer

  bucket = each.value.id

  versioning_configuration {
    status = "Enabled"
  }
}

# -----------------------------------------------------------------------------
# Server-Side Encryption
# -----------------------------------------------------------------------------

resource "aws_s3_bucket_server_side_encryption_configuration" "layer" {
  for_each = aws_s3_bucket.layer

  bucket = each.value.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.kms_key_arn != "" ? "aws:kms" : "AES256"
      kms_master_key_id = var.kms_key_arn != "" ? var.kms_key_arn : null
    }
    bucket_key_enabled = var.kms_key_arn != "" ? true : false
  }
}

# -----------------------------------------------------------------------------
# Lifecycle Configuration
# -----------------------------------------------------------------------------

resource "aws_s3_bucket_lifecycle_configuration" "layer" {
  for_each = {
    for layer in var.layers : layer => local.lifecycle_rules[layer]
    if contains(keys(local.lifecycle_rules), layer)
  }

  bucket = aws_s3_bucket.layer[each.key].id

  rule {
    id     = "${each.key}-tiering"
    status = "Enabled"

    filter {}

    dynamic "transition" {
      for_each = each.value.transitions

      content {
        days          = transition.value.days
        storage_class = transition.value.storage_class
      }
    }

    dynamic "expiration" {
      for_each = each.value.expiration_days != null ? [each.value.expiration_days] : []

      content {
        days = expiration.value
      }
    }
  }
}

# -----------------------------------------------------------------------------
# Public Access Block
# -----------------------------------------------------------------------------

resource "aws_s3_bucket_public_access_block" "layer" {
  for_each = aws_s3_bucket.layer

  bucket = each.value.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# -----------------------------------------------------------------------------
# Bucket Policy -- Enforce SSL / TLS Only
# -----------------------------------------------------------------------------

resource "aws_s3_bucket_policy" "ssl_only" {
  for_each = aws_s3_bucket.layer

  bucket = each.value.id

  depends_on = [aws_s3_bucket_public_access_block.layer]

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          each.value.arn,
          "${each.value.arn}/*",
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      },
    ]
  })
}
