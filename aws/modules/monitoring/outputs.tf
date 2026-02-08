###############################################################################
# AWS Monitoring Module - Outputs
###############################################################################

# -----------------------------------------------------------------------------
# SNS Topic
# -----------------------------------------------------------------------------

output "sns_topic_arn" {
  description = "The ARN of the SNS topic used for monitoring alert notifications."
  value       = aws_sns_topic.alerts.arn
}

# -----------------------------------------------------------------------------
# CloudWatch Dashboard
# -----------------------------------------------------------------------------

output "dashboard_arn" {
  description = "The ARN of the CloudWatch dashboard for the data platform."
  value       = aws_cloudwatch_dashboard.main.dashboard_arn
}

# -----------------------------------------------------------------------------
# Lambda Error Alarms
# -----------------------------------------------------------------------------

output "lambda_error_alarm_arns" {
  description = "Map of Lambda function names to their corresponding error alarm ARNs."
  value = {
    for fn, alarm in aws_cloudwatch_metric_alarm.lambda_errors : fn => alarm.arn
  }
}

# -----------------------------------------------------------------------------
# Lambda Throttle Alarms
# -----------------------------------------------------------------------------

output "lambda_throttle_alarm_arns" {
  description = "Map of Lambda function names to their corresponding throttle alarm ARNs."
  value = {
    for fn, alarm in aws_cloudwatch_metric_alarm.lambda_throttles : fn => alarm.arn
  }
}
