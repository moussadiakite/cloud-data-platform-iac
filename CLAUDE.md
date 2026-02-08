# CLAUDE.md

## Project Overview

Multi-cloud (Azure + AWS) Terraform project for provisioning production-grade data platforms.
Inspired by real-world missions in energy and agrifood industries.

## Structure

- `azure/modules/` — Reusable Azure modules (Databricks, ADLS Gen2, Container Apps, etc.)
- `aws/modules/` — Reusable AWS modules (S3 Data Lake, Glue, Lambda, etc.)
- `azure/environments/` — Dev/prod environment compositions for Azure
- `aws/environments/` — Dev/prod environment compositions for AWS
- `docs/` — Architecture diagrams and module reference

## Commands

- `terraform fmt -recursive` — Format all HCL files
- `terraform validate` — Validate configuration (run from an environment directory)
- `terraform plan -var-file=terraform.tfvars` — Preview changes
- `tflint --recursive` — Lint all modules
- `tfsec .` — Security scan

## Conventions

- All resources must have tags: project, environment, owner, managed_by=terraform
- No hardcoded secrets — use variables or data sources
- Provider versions are pinned in environment root modules
- Remote state: Azure uses Storage Account backend, AWS uses S3 + DynamoDB
- Medallion architecture: bronze (raw), silver (cleaned), gold (aggregated)
