/**
 * # AWS Monitoring Module
 *
 * This module provisions AWS monitoring infrastructure for the cloud data
 * platform, including:
 *
 * - An SNS topic with KMS encryption for alert notifications
 * - Email subscription for alert delivery
 * - A CloudWatch dashboard with widgets for Lambda invocations/errors,
 *   S3 bucket size metrics, Glue crawler status, and a project title
 * - CloudWatch metric alarms for Lambda errors and throttles (per function)
 * - CloudWatch metric alarms for S3 4xx request errors (per bucket)
 *
 * ## Usage
 *
 * ```hcl
 * module "monitoring" {
 *   source = "./modules/monitoring"
 *
 *   project_name = "myproject"
 *   environment  = "prod"
 *   alert_email  = "ops-team@example.com"
 *
 *   lambda_function_names = [
 *     module.lambda_ingestion.lambda_function_name,
 *   ]
 *
 *   s3_bucket_names = [
 *     module.s3_data_lake.bucket_names["bronze"],
 *     module.s3_data_lake.bucket_names["silver"],
 *     module.s3_data_lake.bucket_names["gold"],
 *   ]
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

data "aws_region" "current" {}

# -----------------------------------------------------------------------------
# Locals
# -----------------------------------------------------------------------------

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  tags = merge(var.tags, {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "monitoring"
  })

  # Resolve the KMS key ARN: use the provided key or fall back to the
  # AWS-managed default key for SNS.
  sns_kms_key = var.kms_key_arn != "" ? var.kms_key_arn : "alias/aws/sns"
}

# -----------------------------------------------------------------------------
# SNS Topic -- Alert Notifications
# -----------------------------------------------------------------------------

resource "aws_sns_topic" "alerts" {
  name              = "${local.name_prefix}-monitoring-alerts"
  kms_master_key_id = local.sns_kms_key

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-monitoring-alerts"
  })
}

# -----------------------------------------------------------------------------
# SNS Topic Subscription -- Email
# -----------------------------------------------------------------------------

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# -----------------------------------------------------------------------------
# CloudWatch Dashboard
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${local.name_prefix}-data-platform"

  dashboard_body = jsonencode({
    widgets = concat(
      # ------------------------------------------------------------------
      # Text widget -- Project title
      # ------------------------------------------------------------------
      [
        {
          type   = "text"
          x      = 0
          y      = 0
          width  = 24
          height = 1
          properties = {
            markdown = "# ${var.project_name} (${var.environment}) -- Data Platform Dashboard"
          }
        }
      ],

      # ------------------------------------------------------------------
      # Lambda invocations widget
      # ------------------------------------------------------------------
      length(var.lambda_function_names) > 0 ? [
        {
          type   = "metric"
          x      = 0
          y      = 1
          width  = 12
          height = 6
          properties = {
            title   = "Lambda Invocations"
            region  = data.aws_region.current.name
            period  = 300
            stat    = "Sum"
            view    = "timeSeries"
            stacked = false
            metrics = [
              for fn in var.lambda_function_names : [
                "AWS/Lambda", "Invocations",
                "FunctionName", fn
              ]
            ]
          }
        }
      ] : [],

      # ------------------------------------------------------------------
      # Lambda errors widget
      # ------------------------------------------------------------------
      length(var.lambda_function_names) > 0 ? [
        {
          type   = "metric"
          x      = 12
          y      = 1
          width  = 12
          height = 6
          properties = {
            title   = "Lambda Errors"
            region  = data.aws_region.current.name
            period  = 300
            stat    = "Sum"
            view    = "timeSeries"
            stacked = false
            metrics = [
              for fn in var.lambda_function_names : [
                "AWS/Lambda", "Errors",
                "FunctionName", fn
              ]
            ]
          }
        }
      ] : [],

      # ------------------------------------------------------------------
      # S3 bucket size widget
      # ------------------------------------------------------------------
      length(var.s3_bucket_names) > 0 ? [
        {
          type   = "metric"
          x      = 0
          y      = 7
          width  = 12
          height = 6
          properties = {
            title   = "S3 Bucket Size (Bytes)"
            region  = data.aws_region.current.name
            period  = 86400
            stat    = "Average"
            view    = "timeSeries"
            stacked = false
            metrics = [
              for bucket in var.s3_bucket_names : [
                "AWS/S3", "BucketSizeBytes",
                "BucketName", bucket,
                "StorageType", "StandardStorage"
              ]
            ]
          }
        }
      ] : [],

      # ------------------------------------------------------------------
      # Glue crawler success / failure widget
      # ------------------------------------------------------------------
      [
        {
          type   = "metric"
          x      = 12
          y      = 7
          width  = 12
          height = 6
          properties = {
            title   = "Glue Crawler Runs"
            region  = data.aws_region.current.name
            period  = 300
            stat    = "Sum"
            view    = "timeSeries"
            stacked = false
            metrics = [
              ["AWS/Glue", "CrawlerSuccessCount", { label = "Success" }],
              ["AWS/Glue", "CrawlerFailureCount", { label = "Failure" }],
            ]
          }
        }
      ]
    )
  })
}

# -----------------------------------------------------------------------------
# CloudWatch Metric Alarm -- Lambda Errors (one per function)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  for_each = toset(var.lambda_function_names)

  alarm_name          = "${local.name_prefix}-lambda-errors-${each.value}"
  alarm_description   = "Triggers when Lambda function ${each.value} produces >= 5 errors in 10 minutes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 5
  treat_missing_data  = "notBreaching"

  dimensions = {
    FunctionName = each.value
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-lambda-errors-${each.value}"
  })
}

# -----------------------------------------------------------------------------
# CloudWatch Metric Alarm -- Lambda Throttles (one per function)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "lambda_throttles" {
  for_each = toset(var.lambda_function_names)

  alarm_name          = "${local.name_prefix}-lambda-throttles-${each.value}"
  alarm_description   = "Triggers when Lambda function ${each.value} is throttled >= 10 times in 10 minutes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "Throttles"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  treat_missing_data  = "notBreaching"

  dimensions = {
    FunctionName = each.value
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-lambda-throttles-${each.value}"
  })
}

# -----------------------------------------------------------------------------
# CloudWatch Metric Alarm -- S3 4xx Errors (one per bucket)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "s3_4xx_errors" {
  for_each = toset(var.s3_bucket_names)

  alarm_name          = "${local.name_prefix}-s3-4xx-errors-${each.value}"
  alarm_description   = "Triggers when S3 bucket ${each.value} returns >= 50 4xx errors in 10 minutes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "4xxErrors"
  namespace           = "AWS/S3"
  period              = 300
  statistic           = "Sum"
  threshold           = 50
  treat_missing_data  = "notBreaching"

  dimensions = {
    BucketName = each.value
    FilterId   = "AllMetrics"
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-s3-4xx-errors-${each.value}"
  })
}
