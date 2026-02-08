terraform {
  backend "s3" {
    bucket         = "cdp-terraform-state-prod"
    key            = "cloud-data-platform/prod/terraform.tfstate"
    region         = "eu-west-1"
    dynamodb_table = "cdp-terraform-locks-prod"
    encrypt        = true
  }
}
