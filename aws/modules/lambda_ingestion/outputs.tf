###############################################################################
# Lambda Ingestion Module - Outputs
###############################################################################

# -----------------------------------------------------------------------------
# Lambda Function
# -----------------------------------------------------------------------------

output "lambda_function_arn" {
  description = "The ARN of the ingestion Lambda function."
  value       = aws_lambda_function.ingestion.arn
}

output "lambda_function_name" {
  description = "The name of the ingestion Lambda function."
  value       = aws_lambda_function.ingestion.function_name
}

output "lambda_function_invoke_arn" {
  description = "The invoke ARN of the ingestion Lambda function (for API Gateway or other integrations)."
  value       = aws_lambda_function.ingestion.invoke_arn
}

# -----------------------------------------------------------------------------
# IAM Role
# -----------------------------------------------------------------------------

output "lambda_role_arn" {
  description = "The ARN of the IAM execution role used by the ingestion Lambda function."
  value       = aws_iam_role.lambda.arn
}

# -----------------------------------------------------------------------------
# Dead-Letter Queue
# -----------------------------------------------------------------------------

output "dlq_arn" {
  description = "The ARN of the SQS dead-letter queue for failed Lambda invocations."
  value       = aws_sqs_queue.dlq.arn
}

output "dlq_url" {
  description = "The URL of the SQS dead-letter queue for failed Lambda invocations."
  value       = aws_sqs_queue.dlq.url
}

# -----------------------------------------------------------------------------
# EventBridge Schedule Rule
# -----------------------------------------------------------------------------

output "cloudwatch_event_rule_arn" {
  description = "The ARN of the EventBridge schedule rule that triggers the ingestion Lambda."
  value       = aws_cloudwatch_event_rule.schedule.arn
}

# -----------------------------------------------------------------------------
# CloudWatch Log Group
# -----------------------------------------------------------------------------

output "log_group_name" {
  description = "The name of the CloudWatch Log Group for the ingestion Lambda function."
  value       = aws_cloudwatch_log_group.lambda.name
}
