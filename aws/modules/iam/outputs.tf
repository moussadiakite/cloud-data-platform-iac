output "data_engineer_role_arn" {
  description = "ARN of the data engineer IAM role"
  value       = aws_iam_role.data_engineer.arn
}

output "data_engineer_role_name" {
  description = "Name of the data engineer IAM role"
  value       = aws_iam_role.data_engineer.name
}

output "glue_service_role_arn" {
  description = "ARN of the Glue service IAM role"
  value       = aws_iam_role.glue_service_role.arn
}

output "glue_service_role_name" {
  description = "Name of the Glue service IAM role"
  value       = aws_iam_role.glue_service_role.name
}

output "lambda_execution_role_arn" {
  description = "ARN of the Lambda execution IAM role"
  value       = aws_iam_role.lambda_execution_role.arn
}

output "lambda_execution_role_name" {
  description = "Name of the Lambda execution IAM role"
  value       = aws_iam_role.lambda_execution_role.name
}

output "s3_data_lake_policy_arn" {
  description = "ARN of the S3 data lake access IAM policy"
  value       = aws_iam_policy.s3_data_lake_access.arn
}

output "glue_access_policy_arn" {
  description = "ARN of the Glue catalog access IAM policy"
  value       = aws_iam_policy.glue_access.arn
}
