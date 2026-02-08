###############################################################################
# S3 Data Lake Module - Outputs
###############################################################################

# -----------------------------------------------------------------------------
# Bucket IDs
# -----------------------------------------------------------------------------

output "bucket_ids" {
  description = "A map of data lake layer names to their S3 bucket IDs."
  value = {
    for layer, bucket in aws_s3_bucket.layer :
    layer => bucket.id
  }
}

# -----------------------------------------------------------------------------
# Bucket ARNs
# -----------------------------------------------------------------------------

output "bucket_arns" {
  description = "A map of data lake layer names to their S3 bucket ARNs."
  value = {
    for layer, bucket in aws_s3_bucket.layer :
    layer => bucket.arn
  }
}

# -----------------------------------------------------------------------------
# Bucket Names
# -----------------------------------------------------------------------------

output "bucket_names" {
  description = "A map of data lake layer names to their S3 bucket names."
  value = {
    for layer, bucket in aws_s3_bucket.layer :
    layer => bucket.bucket
  }
}
