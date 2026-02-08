terraform {
  backend "s3" {
    bucket         = "cdp-terraform-state-dev"
    key            = "cloud-data-platform/dev/terraform.tfstate"
    region         = "eu-west-1"
    dynamodb_table = "cdp-terraform-locks-dev"
    encrypt        = true
  }
}
