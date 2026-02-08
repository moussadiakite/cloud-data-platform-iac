/**
 * # AWS Lambda Ingestion Module
 *
 * This module provisions a scheduled Lambda-based data ingestion pipeline for
 * the cloud data platform, including:
 *
 * - A Lambda function with configurable runtime, memory, timeout, VPC
 *   placement, and environment variables
 * - An IAM execution role with least-privilege policies for S3, CloudWatch
 *   Logs, SQS (dead-letter queue), and VPC networking
 * - A CloudWatch Log Group with configurable retention
 * - An SQS dead-letter queue with server-side encryption for failed
 *   invocations
 * - An EventBridge (CloudWatch Events) schedule rule to trigger the Lambda
 *   on a configurable cron or rate expression
 * - An optional SQS event source mapping for queue-driven ingestion
 *
 * ## Usage
 *
 * ```hcl
 * module "lambda_ingestion" {
 *   source = "./modules/lambda_ingestion"
 *
 *   project_name    = "myproject"
 *   environment     = "dev"
 *   lambda_zip_path = "${path.module}/artifacts/ingestion.zip"
 *   target_bucket_arn = module.s3_data_lake.bucket_arns["bronze"]
 *
 *   schedule_expression = "rate(1 hour)"
 *
 *   subnet_ids         = module.networking.private_subnet_ids
 *   security_group_ids = [module.networking.lambda_security_group_id]
 *
 *   lambda_env_vars = {
 *     TARGET_BUCKET = module.s3_data_lake.bucket_names["bronze"]
 *   }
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
    Module      = "lambda_ingestion"
  })
}

# -----------------------------------------------------------------------------
# IAM Role -- Lambda Execution Role
# -----------------------------------------------------------------------------

resource "aws_iam_role" "lambda" {
  name = "${local.name_prefix}-ingestion-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowLambdaAssumeRole"
        Effect    = "Allow"
        Principal = { Service = "lambda.amazonaws.com" }
        Action    = "sts:AssumeRole"
      },
    ]
  })

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-ingestion-lambda-role"
  })
}

# -----------------------------------------------------------------------------
# IAM Inline Policy -- Least-Privilege Permissions
# -----------------------------------------------------------------------------

resource "aws_iam_role_policy" "lambda" {
  name = "${local.name_prefix}-ingestion-lambda-policy"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowS3ReadWrite"
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
        ]
        Resource = "${var.target_bucket_arn}/*"
      },
      {
        Sid    = "AllowCloudWatchLogs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
        ]
        Resource = "${aws_cloudwatch_log_group.lambda.arn}:*"
      },
      {
        Sid    = "AllowSQSDLQ"
        Effect = "Allow"
        Action = [
          "sqs:SendMessage",
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
        ]
        Resource = aws_sqs_queue.dlq.arn
      },
      {
        Sid    = "AllowVPCNetworking"
        Effect = "Allow"
        Action = [
          "ec2:CreateNetworkInterface",
          "ec2:DescribeNetworkInterfaces",
          "ec2:DeleteNetworkInterface",
        ]
        Resource = "*"
      },
    ]
  })
}

# -----------------------------------------------------------------------------
# CloudWatch Log Group
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${local.name_prefix}-ingestion"
  retention_in_days = var.log_retention_in_days

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-ingestion-logs"
  })
}

# -----------------------------------------------------------------------------
# SQS Dead-Letter Queue
# -----------------------------------------------------------------------------

resource "aws_sqs_queue" "dlq" {
  name                      = "${local.name_prefix}-ingestion-dlq"
  message_retention_seconds = 1209600 # 14 days
  sqs_managed_sse_enabled   = true

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-ingestion-dlq"
  })
}

# -----------------------------------------------------------------------------
# Lambda Function
# -----------------------------------------------------------------------------

resource "aws_lambda_function" "ingestion" {
  function_name    = "${local.name_prefix}-ingestion"
  role             = aws_iam_role.lambda.arn
  runtime          = var.runtime
  handler          = var.handler
  filename         = var.lambda_zip_path
  source_code_hash = filebase64sha256(var.lambda_zip_path)
  memory_size      = var.memory_size
  timeout          = var.timeout
  layers           = var.lambda_layers

  environment {
    variables = var.lambda_env_vars
  }

  dead_letter_config {
    target_arn = aws_sqs_queue.dlq.arn
  }

  dynamic "vpc_config" {
    for_each = length(var.subnet_ids) > 0 && length(var.security_group_ids) > 0 ? [1] : []

    content {
      subnet_ids         = var.subnet_ids
      security_group_ids = var.security_group_ids
    }
  }

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-ingestion"
  })

  depends_on = [
    aws_iam_role_policy.lambda,
    aws_cloudwatch_log_group.lambda,
  ]
}

# -----------------------------------------------------------------------------
# SQS Event Source Mapping (optional -- queue-driven ingestion)
# -----------------------------------------------------------------------------

resource "aws_lambda_event_source_mapping" "sqs_trigger" {
  count = var.sqs_source_arn != "" ? 1 : 0

  event_source_arn = var.sqs_source_arn
  function_name    = aws_lambda_function.ingestion.arn
  batch_size       = 10
  enabled          = true
}

# -----------------------------------------------------------------------------
# EventBridge Schedule Rule
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_event_rule" "schedule" {
  name                = "${local.name_prefix}-ingestion-schedule"
  description         = "Triggers the ${local.name_prefix}-ingestion Lambda on a schedule."
  schedule_expression = var.schedule_expression

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-ingestion-schedule"
  })
}

# -----------------------------------------------------------------------------
# EventBridge Target -- Lambda
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_event_target" "lambda" {
  rule      = aws_cloudwatch_event_rule.schedule.name
  target_id = "${local.name_prefix}-ingestion"
  arn       = aws_lambda_function.ingestion.arn
}

# -----------------------------------------------------------------------------
# Lambda Permission -- Allow EventBridge to Invoke
# -----------------------------------------------------------------------------

resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowEventBridgeInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ingestion.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.schedule.arn
}
