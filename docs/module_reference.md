# Module Reference

## Azure Modules

| Module | Description | Key Variables | Key Outputs |
|--------|-------------|---------------|-------------|
| `networking` | VNet, subnets (databricks-public, databricks-private, container-apps, private-endpoints), NSGs, Private DNS zones | `vnet_cidr` -- VNet address space (default `10.0.0.0/16`); `subnet_cidrs` -- CIDR blocks per subnet; `project_name` -- naming prefix; `environment` -- dev/staging/prod | `vnet_id` -- VNet resource ID; `subnet_ids` -- map of subnet names to IDs; `nsg_ids` -- map of NSG IDs; `private_dns_zone_ids` -- map of DNS zone IDs |
| `data_lake` | ADLS Gen2 storage account with HNS, bronze/silver/gold filesystems, lifecycle policies, network rules, optional private endpoint | `replication_type` -- LRS/GRS/ZRS/GZRS; `containers` -- filesystem names (default bronze/silver/gold); `allowed_subnet_ids` -- subnets for network rules; `private_endpoint_subnet_id` -- PE subnet | `storage_account_id` -- storage account resource ID; `storage_account_name` -- account name; `primary_dfs_endpoint` -- DFS endpoint URL |
| `databricks_workspace` | Databricks workspace with VNet injection, Access Connector, optional Key Vault secret scope, cluster cost control policy | `sku` -- standard/premium/trial; `vnet_id` -- VNet for injection; `public_subnet_name` / `private_subnet_name` -- delegated subnets; `no_public_ip` -- secure cluster connectivity | `workspace_id` -- workspace resource ID; `workspace_url` -- browser URL; `access_connector_id` -- Access Connector ID |
| `container_apps` | Container App Environment with Log Analytics, configurable Container Apps with scaling, ingress, and environment variables | `subnet_id` -- infrastructure subnet; `container_apps` -- list of app definitions (name, image, cpu, memory, port, scaling); `log_analytics_retention_days` -- log retention | `environment_id` -- Container App Environment ID; `app_urls` -- map of app names to FQDNs; `app_ids` -- map of app names to resource IDs |
| `monitoring` | Log Analytics Workspace, Application Insights, Action Group, consumption budget alerts, pipeline failure alert | `alert_email` -- notification email; `monthly_budget` -- budget threshold (default 1000); `log_retention_days` -- retention period (default 90); `log_analytics_sku` -- workspace SKU | `log_analytics_workspace_id` -- workspace ID; `application_insights_id` -- App Insights ID; `action_group_id` -- action group ID |
| `iam` | User-assigned managed identity, RBAC role assignments for data lake and Databricks, custom role assignments | `data_lake_id` -- storage account ID for Blob Contributor role; `databricks_workspace_id` -- workspace ID for Contributor role; `role_assignments` -- custom role list; `project_name` -- naming prefix | `managed_identity_id` -- identity resource ID; `managed_identity_principal_id` -- principal ID; `role_assignment_ids` -- map of assignment IDs |

## AWS Modules

| Module | Description | Key Variables | Key Outputs |
|--------|-------------|---------------|-------------|
| `networking` | VPC with public/private subnets across 2 AZs, NAT Gateway, Internet Gateway, S3 and DynamoDB VPC endpoints, security groups | `vpc_cidr` -- VPC CIDR (default `10.0.0.0/16`); `public_subnet_cidrs` -- public subnet CIDRs; `private_subnet_cidrs` -- private subnet CIDRs; `project_name` -- naming prefix | `vpc_id` -- VPC ID; `private_subnet_ids` -- list of private subnet IDs; `lambda_security_group_id` -- Lambda SG ID; `s3_endpoint_id` -- S3 endpoint ID |
| `s3_data_lake` | S3 buckets per medallion layer with versioning, SSE, lifecycle policies, public access block, SSL-only bucket policies | `layers` -- layer names (default bronze/silver/gold); `kms_key_arn` -- KMS key for SSE-KMS; `force_destroy` -- allow deletion with objects (dev only); `project_name` -- naming prefix | `bucket_ids` -- map of layer to bucket ID; `bucket_arns` -- map of layer to bucket ARN; `bucket_names` -- map of layer to bucket name |
| `glue_catalog` | Glue Catalog databases and crawlers per layer, IAM role for crawlers with S3 read access | `s3_bucket_arns` -- bucket ARNs for IAM policy; `s3_bucket_paths` -- map of layer to S3 path; `crawler_schedule` -- cron schedule (default daily 1 AM UTC); `layers` -- layer names | `database_names` -- map of layer to DB name; `database_arns` -- map of layer to DB ARN; `crawler_names` -- map of layer to crawler name |
| `lambda_ingestion` | Lambda function with EventBridge schedule, SQS DLQ, CloudWatch Logs, VPC placement, optional SQS event source | `lambda_zip_path` -- deployment package path; `target_bucket_arn` -- bronze bucket ARN; `schedule_expression` -- EventBridge schedule (default hourly); `subnet_ids` / `security_group_ids` -- VPC config | `lambda_function_arn` -- function ARN; `lambda_function_name` -- function name; `dlq_arn` -- dead-letter queue ARN; `cloudwatch_event_rule_arn` -- schedule rule ARN |
| `monitoring` | SNS topic with KMS encryption, CloudWatch dashboard, Lambda error/throttle alarms, S3 4xx error alarms | `alert_email` -- notification email; `lambda_function_names` -- functions to monitor; `s3_bucket_names` -- buckets to monitor; `kms_key_arn` -- custom KMS key for SNS | `sns_topic_arn` -- SNS topic ARN; `dashboard_arn` -- dashboard ARN; `lambda_error_alarm_arns` -- map of error alarm ARNs |
| `iam` | Data engineer, Glue service, and Lambda execution roles with scoped S3 and Glue policies | `trusted_role_arns` -- ARNs allowed to assume data engineer role; `s3_bucket_arns` -- bucket ARNs for access policies; `glue_database_arns` -- database ARNs for Glue policies; `project_name` -- naming prefix | `data_engineer_role_arn` -- data engineer role ARN; `glue_service_role_arn` -- Glue role ARN; `lambda_execution_role_arn` -- Lambda role ARN |

## Common Patterns

### Tagging Convention

All modules apply a consistent set of default tags to every resource:

| Tag Key       | Value                          | Purpose                          |
|---------------|--------------------------------|----------------------------------|
| `Project`     | Value of `project_name` var    | Identifies the project           |
| `Environment` | Value of `environment` var     | Identifies the deployment stage  |
| `ManagedBy`   | `terraform`                    | Indicates IaC management         |
| `Module`      | Module name (e.g., `networking`) | Traces resource to source module |

Additional tags can be passed through the `tags` variable on every module, and they are merged with the defaults.

### Naming Convention

All resources follow the pattern:

```
{project_name}-{environment}-{resource_type}
```

Examples:
- VNet: `myproject-dev-vnet`
- Subnet: `myproject-dev-snet-databricks-public`
- Databricks workspace: `myproject-dev-dbw`
- S3 bucket: `myproject-dev-bronze-123456789012`
- Lambda function: `myproject-dev-ingestion`

The `project_name` variable is validated to contain only alphanumeric characters and hyphens, with a maximum length of 24 characters. The `environment` variable is restricted to `dev`, `staging`, or `prod`.

### Environment Separation

Each environment (dev, staging, prod) has its own directory under `{cloud}/environments/`:

```
azure/
  environments/
    dev/
      main.tf
      variables.tf
      backend.tf
    prod/
      main.tf
      variables.tf
      backend.tf
  modules/
    ...

aws/
  environments/
    dev/
      main.tf
      variables.tf
      backend.tf
    prod/
      main.tf
      variables.tf
      backend.tf
  modules/
    ...
```

Environments share the same module source code but differ in variable values (e.g., smaller SKUs in dev, stricter security in prod). Each environment has its own state file and backend configuration.

### Remote State Configuration

**Azure** uses an Azure Storage Account backend:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "stterraformstatedev"
    container_name       = "tfstate"
    key                  = "cloud-data-platform/dev/terraform.tfstate"
  }
}
```

**AWS** uses an S3 backend with DynamoDB locking:

```hcl
terraform {
  backend "s3" {
    bucket         = "cdp-terraform-state-dev"
    key            = "cloud-data-platform/dev/terraform.tfstate"
    region         = "eu-west-1"
    dynamodb_table = "cdp-terraform-locks-dev"
    encrypt        = true
  }
}
```

Both configurations use environment-specific state files to prevent cross-environment interference. The AWS backend enables encryption at rest and DynamoDB state locking to prevent concurrent modifications.

## Usage Examples

### Calling an Azure module

```hcl
module "data_lake" {
  source = "../../modules/data_lake"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  project_name        = "myproject"
  environment         = "dev"

  replication_type           = "LRS"
  allowed_subnet_ids         = [module.networking.subnet_ids["private-endpoints"]]
  private_endpoint_subnet_id = module.networking.subnet_ids["private-endpoints"]
  private_dns_zone_id        = module.networking.private_dns_zone_ids["dfs"]

  tags = {
    Team = "data-engineering"
  }
}
```

### Calling an AWS module

```hcl
module "s3_data_lake" {
  source = "../../modules/s3_data_lake"

  project_name  = "myproject"
  environment   = "dev"
  force_destroy = true

  tags = {
    Team = "data-engineering"
  }
}

module "glue_catalog" {
  source = "../../modules/glue_catalog"

  project_name = "myproject"
  environment  = "dev"

  s3_bucket_arns = values(module.s3_data_lake.bucket_arns)
  s3_bucket_paths = {
    for layer, name in module.s3_data_lake.bucket_names :
    layer => "s3://${name}/"
  }

  tags = {
    Team = "data-engineering"
  }
}
```

### Wiring modules together

Modules are designed to be composed through outputs. For example, the networking module outputs subnet IDs and DNS zone IDs that other modules consume:

```hcl
module "networking" {
  source       = "../../modules/networking"
  project_name = "myproject"
  environment  = "dev"
  # ...
}

module "data_lake" {
  source = "../../modules/data_lake"
  # ...
  allowed_subnet_ids         = [module.networking.subnet_ids["private-endpoints"]]
  private_endpoint_subnet_id = module.networking.subnet_ids["private-endpoints"]
  private_dns_zone_id        = module.networking.private_dns_zone_ids["dfs"]
}

module "databricks_workspace" {
  source = "../../modules/databricks_workspace"
  # ...
  vnet_id             = module.networking.vnet_id
  public_subnet_name  = "${var.project_name}-${local.environment}-snet-databricks-public"
  private_subnet_name = "${var.project_name}-${local.environment}-snet-databricks-private"
}

module "iam" {
  source = "../../modules/iam"
  # ...
  data_lake_id            = module.data_lake.storage_account_id
  databricks_workspace_id = module.databricks_workspace.workspace_id
}
```
