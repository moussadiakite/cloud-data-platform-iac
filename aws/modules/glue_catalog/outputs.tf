###############################################################################
# Glue Catalog Module - Outputs
###############################################################################

# -----------------------------------------------------------------------------
# Database Names
# -----------------------------------------------------------------------------

output "database_names" {
  description = "A map of data lake layer names to their Glue Catalog database names."
  value = {
    for layer, db in aws_glue_catalog_database.layer :
    layer => db.name
  }
}

# -----------------------------------------------------------------------------
# Database ARNs
# -----------------------------------------------------------------------------

output "database_arns" {
  description = "A map of data lake layer names to their Glue Catalog database ARNs."
  value = {
    for layer, db in aws_glue_catalog_database.layer :
    layer => db.arn
  }
}

# -----------------------------------------------------------------------------
# Crawler Names
# -----------------------------------------------------------------------------

output "crawler_names" {
  description = "A map of data lake layer names to their Glue crawler names."
  value = {
    for layer, crawler in aws_glue_crawler.layer :
    layer => crawler.name
  }
}

# -----------------------------------------------------------------------------
# Crawler Role ARN
# -----------------------------------------------------------------------------

output "crawler_role_arn" {
  description = "The ARN of the IAM role used by the Glue crawlers."
  value       = aws_iam_role.glue_crawler.arn
}
