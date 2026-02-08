###############################################################################
# Networking Module - Outputs
###############################################################################

# --- VPC ---

output "vpc_id" {
  description = "The ID of the VPC."
  value       = aws_vpc.main.id
}

output "vpc_cidr_block" {
  description = "The CIDR block of the VPC."
  value       = aws_vpc.main.cidr_block
}

# --- Subnets ---

output "public_subnet_ids" {
  description = "List of IDs of the public subnets."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "List of IDs of the private subnets."
  value       = aws_subnet.private[*].id
}

# --- NAT Gateway ---

output "nat_gateway_id" {
  description = "The ID of the NAT gateway."
  value       = aws_nat_gateway.main.id
}

# --- VPC Endpoints ---

output "s3_endpoint_id" {
  description = "The ID of the S3 VPC gateway endpoint."
  value       = aws_vpc_endpoint.s3.id
}

output "dynamodb_endpoint_id" {
  description = "The ID of the DynamoDB VPC gateway endpoint."
  value       = aws_vpc_endpoint.dynamodb.id
}

# --- Security Groups ---

output "lambda_security_group_id" {
  description = "The ID of the Lambda security group (HTTPS outbound only)."
  value       = aws_security_group.lambda.id
}

output "data_processing_security_group_id" {
  description = "The ID of the data processing security group (HTTPS outbound + internal VPC traffic)."
  value       = aws_security_group.data_processing.id
}
