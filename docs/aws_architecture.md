# AWS Architecture

## Overview

This AWS data platform architecture delivers a serverless, event-driven analytics foundation for energy and agrifood use cases. It uses Amazon S3 as the data lake backbone with medallion-pattern buckets (bronze, silver, gold), AWS Lambda for lightweight ingestion triggered by EventBridge schedules, and AWS Glue for schema discovery and cataloging. All compute runs within a VPC with private subnets and gateway endpoints, while CloudWatch and SNS provide monitoring and alerting. IAM roles follow least-privilege principles with scoped policies for each service.

## Architecture Diagram

```mermaid
graph LR
    subgraph Sources["Data Sources"]
        IoT["IoT Devices"]
        APIs["External APIs"]
        S3Upload["S3 Uploads"]
    end

    subgraph EventDriven["Event-Driven Ingestion"]
        EB["EventBridge"]
        Lambda["Lambda (Ingestion)"]
        DLQ["SQS Dead-Letter Queue"]
    end

    subgraph VPC["VPC"]
        subgraph PrivateSubnets["Private Subnets"]
            LambdaVPC["Lambda (VPC)"]
        end
        subgraph PublicSubnets["Public Subnets"]
            NAT["NAT Gateway"]
        end
        S3EP["S3 VPC Endpoint"]
        DynEP["DynamoDB VPC Endpoint"]
    end

    subgraph DataLake["S3 Data Lake"]
        Bronze["Bronze Bucket"]
        Silver["Silver Bucket"]
        Gold["Gold Bucket"]
    end

    subgraph Catalog["Glue Data Catalog"]
        CrawlerB["Crawler (Bronze)"]
        CrawlerS["Crawler (Silver)"]
        CrawlerG["Crawler (Gold)"]
        DB["Glue Databases"]
    end

    subgraph Monitoring["Monitoring & Alerts"]
        CW["CloudWatch"]
        SNS["SNS Topic"]
        Dashboard["CloudWatch Dashboard"]
    end

    subgraph IAM["IAM"]
        DataEng["Data Engineer Role"]
        GlueRole["Glue Service Role"]
        LambdaRole["Lambda Execution Role"]
    end

    IoT --> EB
    APIs --> EB
    S3Upload --> EB
    EB --> Lambda
    Lambda --> Bronze
    Lambda --> DLQ
    LambdaVPC --> S3EP
    S3EP --> DataLake
    Bronze --> CrawlerB
    Silver --> CrawlerS
    Gold --> CrawlerG
    CrawlerB --> DB
    CrawlerS --> DB
    CrawlerG --> DB
    CW -.-> Lambda
    CW -.-> DataLake
    CW --> SNS
    CW --> Dashboard
    IAM -.-> Lambda
    IAM -.-> Catalog
    IAM -.-> DataLake
```

## Module Descriptions

### networking

Provisions a production-ready VPC with two public and two private subnets across two availability zones. Includes an Internet Gateway, a single NAT Gateway in the first public AZ for cost efficiency, route tables for public and private traffic, gateway VPC endpoints for S3 and DynamoDB (no additional cost), and security groups for Lambda (HTTPS outbound only) and data processing workloads (HTTPS outbound plus internal VPC traffic).

### s3_data_lake

Creates one S3 bucket per medallion layer (bronze, silver, gold), named with the AWS account ID for global uniqueness. Enables versioning, configures server-side encryption (SSE-S3 by default, SSE-KMS when a key ARN is provided), blocks all public access, enforces SSL-only bucket policies, and applies per-layer lifecycle rules for storage class transitions and expiration.

### glue_catalog

Provisions one Glue Catalog database per data lake layer. Creates an IAM role for crawlers with the AWSGlueServiceRole managed policy and an inline S3 read policy scoped to the data lake buckets. Deploys one Glue crawler per layer on a configurable daily schedule to discover and catalog schemas automatically.

### lambda_ingestion

Deploys a Lambda function for data ingestion with configurable runtime, memory, timeout, and VPC placement. Includes an IAM execution role with least-privilege policies for S3, CloudWatch Logs, SQS, and VPC networking. Provisions a CloudWatch Log Group, an SQS dead-letter queue with SSE, an EventBridge schedule rule, and an optional SQS event source mapping for queue-driven ingestion.

### monitoring

Creates an SNS topic with KMS encryption for alert notifications with email subscription. Builds a CloudWatch dashboard with widgets for Lambda invocations, Lambda errors, S3 bucket sizes, and Glue crawler status. Deploys per-function CloudWatch alarms for Lambda errors and throttles, and per-bucket alarms for S3 4xx errors.

### iam

Manages three IAM roles with least-privilege access: a data engineer role (assumable with MFA, scoped S3 and Glue access), a Glue service role (for ETL job execution with the AWSGlueServiceRole managed policy and S3 access), and a Lambda execution role (with CloudWatch Logs and S3 permissions). Creates reusable IAM policies for S3 data lake access and Glue catalog operations.

## Security

### Encryption

- **S3 buckets**: Server-side encryption enabled on all buckets. SSE-S3 (AES256) by default, SSE-KMS when a KMS key ARN is provided. Bucket key enabled for KMS to reduce API costs.
- **SQS dead-letter queue**: SQS-managed SSE enabled.
- **SNS topic**: Encrypted with KMS (default AWS-managed SNS key or a custom key).

### Bucket Policies

Every S3 bucket enforces SSL-only access through a bucket policy that denies all `s3:*` actions when `aws:SecureTransport` is false. Public access is fully blocked on all buckets (block public ACLs, block public policy, ignore public ACLs, restrict public buckets).

### VPC Endpoints

Gateway VPC endpoints for S3 and DynamoDB route traffic over the AWS backbone network, avoiding NAT Gateway data transfer costs and keeping data off the public internet. Lambda functions deployed in private subnets access S3 through the VPC endpoint.

### Least-Privilege IAM

Each service has a dedicated IAM role with narrowly scoped permissions:

- **Lambda**: Can only write to the target bronze bucket, create CloudWatch log streams in its own log group, and send messages to its dead-letter queue.
- **Glue crawlers**: Read-only access to data lake buckets.
- **Data engineer**: Scoped S3 object access (Get, Put, List) and Glue catalog operations (read, create, update, delete tables). Requires MFA for role assumption.

## Event-Driven Ingestion Pattern

The ingestion pipeline is fully serverless and event-driven:

1. **EventBridge schedule rule**: Triggers the Lambda function on a configurable schedule (default: hourly).
2. **Lambda function**: Executes ingestion logic, fetches data from external sources, and writes raw data to the S3 bronze bucket.
3. **Dead-letter queue**: Failed invocations are routed to an SQS DLQ with 14-day retention for investigation and replay.
4. **Optional SQS trigger**: The Lambda can also be triggered by messages on an SQS queue for event-driven ingestion beyond scheduled runs.

This pattern eliminates the need for always-on compute and scales automatically with workload volume.

## Cost Optimization

### Storage Lifecycle Policies

Each data lake layer has tailored lifecycle rules to minimize storage costs:

| Layer  | Transition to STANDARD_IA | Transition to GLACIER | Expiration  |
|--------|---------------------------|-----------------------|-------------|
| Bronze | 30 days                   | 90 days               | 365 days    |
| Silver | 60 days                   | 180 days              | None        |
| Gold   | 90 days                   | None                  | None        |

Bronze data follows the most aggressive tiering since it is replaced by cleansed silver data. Gold data stays in Standard/IA for fast query access.

### Single NAT Gateway

A single NAT Gateway is deployed in the first public AZ rather than one per AZ. This reduces the fixed hourly cost while maintaining outbound internet access for private subnet resources. For production workloads requiring high availability, a second NAT Gateway can be added.

### VPC Gateway Endpoints

S3 and DynamoDB gateway endpoints incur no additional cost and eliminate NAT Gateway data processing charges for traffic to these services.

### Serverless Compute

Lambda functions are billed per invocation and duration, with no idle cost. SQS-managed encryption avoids KMS API call charges. The Glue crawlers run on a daily schedule by default, minimizing crawler DPU-hours.

### SNS Encryption

The default configuration uses the AWS-managed SNS key (`alias/aws/sns`), which incurs no additional KMS charges compared to a customer-managed key.
