<!--
topics: terraform, infrastructure-as-code, azure, aws, multi-cloud, data-platform, databricks, data-lake, iac, devops, cloud-architecture, medallion-architecture
description: Production-grade multi-cloud Terraform modules for provisioning data platforms on Azure and AWS. Features Databricks, ADLS Gen2, S3 Data Lake, Glue Catalog, Lambda ingestion, and full networking/monitoring/IAM stacks.
-->

# Cloud Data Platform IaC

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5-blue?style=flat-square&logo=terraform)](https://www.terraform.io/)
[![CI](https://img.shields.io/github/actions/workflow/status/moussadiakite/cloud-data-platform-iac/terraform-validate.yml?style=flat-square&label=CI)](https://github.com/moussadiakite/cloud-data-platform-iac/actions)
[![tfsec](https://img.shields.io/github/actions/workflow/status/moussadiakite/cloud-data-platform-iac/tfsec.yml?style=flat-square&label=tfsec&color=blueviolet)](https://github.com/moussadiakite/cloud-data-platform-iac/actions)
[![License](https://img.shields.io/badge/License-Apache%202.0-green?style=flat-square)](LICENSE)
[![Azure](https://img.shields.io/badge/Cloud-Azure-0078D4?style=flat-square&logo=microsoftazure)](azure/)
[![AWS](https://img.shields.io/badge/Cloud-AWS-FF9900?style=flat-square&logo=amazonaws)](aws/)

Production-grade, multi-cloud Terraform modules for provisioning complete data platforms on **Azure** and **AWS**. Designed from real-world missions in **energy** and **agrifood** industries, this project demonstrates multi-cloud mastery and IaC best practices.

## Architecture

### Azure Data Platform

```mermaid
graph LR
    subgraph Sources["Data Sources"]
        IoT["IoT Sensors"]
        API["REST APIs"]
        Batch["Batch Files"]
    end

    subgraph VNet["Azure VNet"]
        subgraph Ingestion
            CA["Container Apps<br/>Streamlit / Flask"]
        end

        subgraph Storage["ADLS Gen2"]
            Bronze["Bronze<br/>Raw Data"]
            Silver["Silver<br/>Cleaned"]
            Gold["Gold<br/>Aggregated"]
        end

        subgraph Processing
            DBX["Databricks<br/>Workspace"]
        end

        subgraph Endpoints["Private Endpoints"]
            PE["DFS / Blob"]
        end
    end

    subgraph Monitoring
        LA["Log Analytics"]
        AI["Application Insights"]
        Budget["Cost Alerts"]
    end

    subgraph Security
        IAM["Managed Identity<br/>Role Assignments"]
        NSG["NSG Rules"]
    end

    IoT --> CA
    API --> CA
    Batch --> CA
    CA --> Bronze
    Bronze --> DBX
    DBX --> Silver
    DBX --> Gold
    Gold --> CA
    Storage --> PE
    VNet --> LA
    VNet --> AI
    IAM --> VNet
    NSG --> VNet
    LA --> Budget
```

### AWS Data Platform

```mermaid
graph LR
    subgraph Sources["Data Sources"]
        IoT["IoT Sensors"]
        API["REST APIs"]
        S3Up["S3 Uploads"]
    end

    subgraph VPC["AWS VPC"]
        subgraph Ingestion
            EB["EventBridge<br/>Schedule"]
            Lambda["Lambda<br/>Ingestion"]
            DLQ["SQS DLQ"]
        end

        subgraph Storage["S3 Data Lake"]
            Bronze["Bronze<br/>Raw Data"]
            Silver["Silver<br/>Cleaned"]
            Gold["Gold<br/>Aggregated"]
        end

        subgraph Catalog
            Glue["Glue Crawlers<br/>+ Catalog"]
        end

        subgraph Network["VPC Endpoints"]
            S3EP["S3 Gateway"]
            DDBEP["DynamoDB Gateway"]
        end
    end

    subgraph Monitoring
        CW["CloudWatch<br/>Dashboard"]
        SNS["SNS Alerts"]
        Alarms["Metric Alarms"]
    end

    subgraph Security
        IAM["IAM Roles<br/>Least Privilege"]
    end

    IoT --> EB
    API --> EB
    S3Up --> EB
    EB --> Lambda
    Lambda --> Bronze
    Lambda --> DLQ
    Bronze --> Glue
    Silver --> Glue
    Gold --> Glue
    Glue --> Bronze
    Glue --> Silver
    Glue --> Gold
    Lambda --> CW
    CW --> Alarms
    Alarms --> SNS
    IAM --> VPC
    Storage --> S3EP
```

## Modules

### Azure

| Module | Description | Key Variables |
|--------|-------------|---------------|
| [`networking`](azure/modules/networking/) | VNet, 4 subnets (Databricks public/private, Container Apps, private endpoints), NSGs, Private DNS zones | `vnet_cidr`, `subnet_cidrs`, `environment` |
| [`data_lake`](azure/modules/data_lake/) | ADLS Gen2 with bronze/silver/gold containers, lifecycle policies, encryption, private endpoint | `replication_type`, `containers`, `allowed_subnet_ids` |
| [`databricks_workspace`](azure/modules/databricks_workspace/) | Premium workspace with VNet injection, cluster policies, access connector, Key Vault secret scope | `sku`, `no_public_ip`, `key_vault_id` |
| [`container_apps`](azure/modules/container_apps/) | Container Apps Environment with configurable apps, autoscaling, ingress | `container_apps`, `subnet_id` |
| [`monitoring`](azure/modules/monitoring/) | Log Analytics, Application Insights, budget alerts, pipeline failure alerts | `alert_email`, `monthly_budget`, `log_retention_days` |
| [`iam`](azure/modules/iam/) | User-assigned managed identity, role assignments, scoped RBAC | `role_assignments`, `data_lake_id`, `databricks_workspace_id` |

### AWS

| Module | Description | Key Variables |
|--------|-------------|---------------|
| [`networking`](aws/modules/networking/) | VPC, public/private subnets (2 AZs), NAT gateway, S3/DynamoDB VPC endpoints, security groups | `vpc_cidr`, `public_subnet_cidrs`, `private_subnet_cidrs` |
| [`s3_data_lake`](aws/modules/s3_data_lake/) | S3 buckets (bronze/silver/gold) with versioning, SSE, lifecycle policies (Glacier transitions), SSL-only policy | `layers`, `kms_key_arn`, `force_destroy` |
| [`glue_catalog`](aws/modules/glue_catalog/) | Glue databases, crawlers per layer, IAM role with scoped S3 read access | `s3_bucket_arns`, `s3_bucket_paths`, `crawler_schedule` |
| [`lambda_ingestion`](aws/modules/lambda_ingestion/) | Lambda function, EventBridge schedule, SQS DLQ, VPC attachment, CloudWatch logs | `lambda_zip_path`, `target_bucket_arn`, `schedule_expression` |
| [`monitoring`](aws/modules/monitoring/) | CloudWatch dashboard, Lambda error/throttle alarms, S3 4xx alarms, SNS notifications | `alert_email`, `lambda_function_names`, `s3_bucket_names` |
| [`iam`](aws/modules/iam/) | Data engineer role, Glue service role, Lambda execution role, scoped policies | `trusted_role_arns`, `s3_bucket_arns`, `glue_database_arns` |

## Quick Start

### Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.5.0
- [tflint](https://github.com/terraform-linters/tflint) (optional, for linting)
- [tfsec](https://github.com/aquasecurity/tfsec) (optional, for security scanning)
- Cloud CLI: [Azure CLI](https://docs.microsoft.com/en-us/cli/azure/) or [AWS CLI](https://aws.amazon.com/cli/)

### Azure

```bash
# Authenticate
az login
az account set --subscription "<SUBSCRIPTION_ID>"

# Navigate to environment
cd azure/environments/dev

# Configure variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# Deploy
terraform init
terraform plan
terraform apply
```

### AWS

```bash
# Authenticate
aws configure
# Or use: export AWS_PROFILE=your-profile

# Navigate to environment
cd aws/environments/dev

# Configure variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# Deploy
terraform init
terraform plan
terraform apply
```

## Project Structure

```
cloud-data-platform-iac/
├── azure/
│   ├── environments/
│   │   ├── dev/                    # Dev environment composition
│   │   └── prod/                   # Prod environment composition
│   └── modules/
│       ├── databricks_workspace/   # Databricks + Unity Catalog
│       ├── data_lake/              # ADLS Gen2 (bronze/silver/gold)
│       ├── container_apps/         # Container Apps for dashboards
│       ├── networking/             # VNet + subnets + NSGs
│       ├── monitoring/             # Log Analytics + alerts
│       └── iam/                    # Managed identity + RBAC
├── aws/
│   ├── environments/
│   │   ├── dev/                    # Dev environment composition
│   │   └── prod/                   # Prod environment composition
│   └── modules/
│       ├── s3_data_lake/           # S3 buckets + lifecycle + encryption
│       ├── glue_catalog/           # Glue databases + crawlers
│       ├── lambda_ingestion/       # Lambda + EventBridge + DLQ
│       ├── networking/             # VPC + subnets + endpoints
│       ├── monitoring/             # CloudWatch + SNS alerts
│       └── iam/                    # IAM roles + policies
├── docs/
│   ├── azure_architecture.md
│   ├── aws_architecture.md
│   └── module_reference.md
└── .github/workflows/             # CI/CD pipelines
```

## Design Principles

- **Medallion Architecture** — Bronze (raw), Silver (cleaned), Gold (aggregated) data layers
- **Least Privilege** — Scoped IAM roles and policies for every service
- **Encryption Everywhere** — At rest (SSE, infrastructure encryption) and in transit (TLS 1.2+, SSL-only policies)
- **Network Isolation** — Private endpoints, VPC endpoints, NSGs, no public IPs in production
- **Cost Control** — Cluster policies, budget alerts, lifecycle policies, scale-to-zero in dev
- **Reusable Modules** — Clean interfaces with typed variables, validations, and documented outputs
- **Environment Parity** — Identical module structure for dev and prod, different configurations

## Documentation

- [Azure Architecture](docs/azure_architecture.md) — Detailed Azure platform design
- [AWS Architecture](docs/aws_architecture.md) — Detailed AWS platform design
- [Module Reference](docs/module_reference.md) — Complete module API reference

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for development guidelines and pull request process.

## License

This project is licensed under the Apache License 2.0 — see the [LICENSE](LICENSE) file for details.

## Contact

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Moussa%20Diakite-0A66C2?style=flat-square&logo=linkedin)](https://www.linkedin.com/in/moussadiakite1304/)
[![Email](https://img.shields.io/badge/Email-moussa.diakite1304%40gmail.com-EA4335?style=flat-square&logo=gmail)](mailto:moussa.diakite1304@gmail.com)
