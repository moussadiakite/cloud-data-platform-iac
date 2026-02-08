# Azure Architecture

## Overview

This Azure data platform architecture provides a production-ready foundation for energy and agrifood analytics workloads. It combines Azure Databricks for scalable data processing, Azure Data Lake Storage Gen2 (ADLS Gen2) for cost-effective storage with the medallion pattern, and Azure Container Apps for lightweight ingestion services and Streamlit dashboards. All components are deployed within a Virtual Network with private endpoints, Network Security Groups, and managed identities enforcing zero-trust access. Monitoring is handled through Log Analytics and Application Insights, with consumption budget alerts to keep costs under control.

## Architecture Diagram

```mermaid
graph LR
    subgraph Sources["Data Sources"]
        IoT["IoT Sensors"]
        APIs["External APIs"]
        Batch["Batch Files"]
    end

    subgraph VNet["Azure Virtual Network"]
        subgraph Ingestion["Container Apps (Ingestion)"]
            CA_Ingest["Ingestion App"]
        end

        subgraph DataLake["ADLS Gen2"]
            Bronze["Bronze Layer"]
            Silver["Silver Layer"]
            Gold["Gold Layer"]
        end

        subgraph Processing["Azure Databricks"]
            DBW["Databricks Workspace"]
        end

        subgraph Dashboard["Container Apps (Serving)"]
            Streamlit["Streamlit Dashboard"]
        end

        PE["Private Endpoints"]
    end

    subgraph Monitoring["Monitoring"]
        LAW["Log Analytics"]
        AppI["App Insights"]
        Budget["Budget Alerts"]
    end

    subgraph IAM["Identity & Access"]
        MI["Managed Identity"]
        RBAC["Role Assignments"]
    end

    IoT --> CA_Ingest
    APIs --> CA_Ingest
    Batch --> CA_Ingest
    CA_Ingest --> Bronze
    Bronze --> DBW
    DBW --> Silver
    DBW --> Gold
    Gold --> Streamlit
    PE --> DataLake
    Monitoring -.-> VNet
    IAM -.-> VNet
```

## Module Descriptions

### networking

Provisions the core network layer: a VNet with configurable CIDR, four subnets (databricks-public, databricks-private, container-apps, private-endpoints), Databricks subnet delegations, Network Security Groups with deny-all-inbound defaults, and Private DNS zones for blob, DFS, and Databricks private link services.

### data_lake

Creates an ADLS Gen2 storage account with hierarchical namespace enabled, TLS 1.2 minimum, and infrastructure encryption. Provisions bronze, silver, and gold filesystems following the medallion architecture. Configures lifecycle policies, network rules with default deny, and an optional private endpoint for the DFS sub-resource.

### databricks_workspace

Deploys an Azure Databricks workspace with premium SKU and VNet injection into dedicated public and private subnets. Includes an Access Connector with system-assigned managed identity for Unity Catalog, an optional Key Vault-backed secret scope, and a cluster policy enforcing cost controls (max workers, autotermination, allowed node types).

### container_apps

Provisions a Container App Environment linked to a VNet subnet with a dedicated Log Analytics workspace. Deploys one or more Container Apps with configurable images, CPU/memory, auto-scaling, external ingress, and environment variables passed as secrets. Used for both ingestion services and Streamlit dashboards.

### monitoring

Sets up a Log Analytics Workspace, Application Insights linked to Log Analytics, an Action Group with email and optional SMS receivers, consumption budget alerts at 80% and 100% thresholds, and a scheduled query rule for pipeline failure detection using Kusto queries.

### iam

Creates a user-assigned managed identity for data platform services. Automatically assigns Storage Blob Data Contributor on the data lake and Contributor on the Databricks workspace when their resource IDs are provided. Supports additional custom role assignments via a flexible input list.

## Networking and Security

### Virtual Network Isolation

All data platform components operate within a single VNet. The network is segmented into four subnets, each with a dedicated NSG:

- **databricks-public / databricks-private**: Delegated to `Microsoft.Databricks/workspaces` for VNet injection. Databricks nodes run inside the VNet with no public IPs when secure cluster connectivity is enabled.
- **container-apps**: Hosts the Container App Environment for ingestion and dashboard workloads.
- **private-endpoints**: Dedicated to Private Endpoints for ADLS Gen2 and other PaaS services.

### Network Security Groups

Each subnet has an NSG with the following baseline rules:

- Deny all inbound traffic by default (priority 4096).
- Allow VNet-to-VNet internal traffic (priority 100).
- Allow HTTPS outbound (port 443, priority 100).

### Private Endpoints and DNS

Private endpoints route traffic to ADLS Gen2 over the Microsoft backbone network, eliminating public internet exposure. Private DNS zones are provisioned for `privatelink.blob.core.windows.net`, `privatelink.dfs.core.windows.net`, and `privatelink.azuredatabricks.net`, with VNet links for automatic resolution.

### Encryption

- ADLS Gen2: HTTPS-only, TLS 1.2 minimum, infrastructure encryption enabled.
- All data at rest is encrypted with Microsoft-managed keys by default.

### Identity

A user-assigned managed identity is provisioned and granted least-privilege RBAC roles (Storage Blob Data Contributor, Contributor) scoped to specific resources rather than the entire subscription.

## Medallion Architecture

The data lake follows the bronze/silver/gold medallion pattern:

| Layer  | Purpose                              | Lifecycle Policy                          |
|--------|--------------------------------------|-------------------------------------------|
| Bronze | Raw, unprocessed data ingestion      | Cool tier after 30 days; delete after 365 days |
| Silver | Cleaned, validated, and conformed    | Cool tier after 90 days                   |
| Gold   | Aggregated, business-ready datasets  | No automatic tiering                      |

Data flows from external sources through Container Apps into the bronze layer. Databricks jobs process bronze data into silver (cleansed, schema-enforced) and then into gold (aggregated, ready for consumption). Streamlit dashboards served via Container Apps read from the gold layer to present analytics to end users.

## Cost Management

### Cluster Policies

The Databricks module enforces a cluster policy with the following constraints:

- **Autotermination**: maximum 120 minutes, default 30 minutes.
- **Workers**: 0 to 10, default 1.
- **Node types**: restricted to Standard_DS3_v2 and Standard_DS4_v2.
- **Spark version**: pinned to 13.3.x-scala2.12.
- **Cost center tag**: automatically applied to all clusters.

### Budget Alerts

The monitoring module creates a consumption budget scoped to the resource group. Notifications are sent at 80% and 100% of the monthly budget threshold to the configured alert email and action group.

### Storage Lifecycle Policies

Automated lifecycle rules reduce storage costs by moving infrequently accessed bronze data to the cool tier after 30 days and deleting it after 365 days. Silver data moves to cool after 90 days. Gold data remains in the hot tier for fast dashboard queries.

### Container Apps Scaling

Container Apps are configured with min_replicas = 0 by default, scaling to zero when idle to eliminate compute costs during periods of inactivity.
