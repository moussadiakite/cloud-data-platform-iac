/**
 * # Monitoring Module
 *
 * This module provisions Azure monitoring infrastructure for the cloud data platform,
 * including Log Analytics, Application Insights, alerting, and budget controls.
 *
 * ## Features
 *
 * - Log Analytics Workspace with configurable retention and SKU
 * - Application Insights linked to Log Analytics
 * - Action Group with email and optional SMS receivers
 * - Consumption budget alerts at 80% and 100% thresholds
 * - Scheduled query alert for pipeline failure detection
 *
 * ## Usage
 *
 * ```hcl
 * module "monitoring" {
 *   source = "./modules/monitoring"
 *
 *   resource_group_name = azurerm_resource_group.main.name
 *   location            = azurerm_resource_group.main.location
 *   project_name        = "cdp"
 *   environment         = "prod"
 *   alert_email         = "ops-team@example.com"
 *   monthly_budget      = 2000
 *
 *   tags = {
 *     ManagedBy = "Terraform"
 *   }
 * }
 * ```
 */

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  default_tags = {
    Project     = var.project_name
    Environment = var.environment
    Module      = "monitoring"
    ManagedBy   = "Terraform"
  }

  tags = merge(local.default_tags, var.tags)
}

# ------------------------------------------------------------------------------
# Data Sources
# ------------------------------------------------------------------------------

data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

# ------------------------------------------------------------------------------
# Log Analytics Workspace
# ------------------------------------------------------------------------------

resource "azurerm_log_analytics_workspace" "this" {
  name                = "${local.name_prefix}-law"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = var.log_analytics_sku
  retention_in_days   = var.log_retention_days

  tags = local.tags
}

# ------------------------------------------------------------------------------
# Application Insights
# ------------------------------------------------------------------------------

resource "azurerm_application_insights" "this" {
  name                = "${local.name_prefix}-appi"
  location            = var.location
  resource_group_name = var.resource_group_name
  workspace_id        = azurerm_log_analytics_workspace.this.id
  application_type    = "other"

  tags = local.tags
}

# ------------------------------------------------------------------------------
# Action Group
# ------------------------------------------------------------------------------

resource "azurerm_monitor_action_group" "this" {
  name                = "${local.name_prefix}-ag"
  resource_group_name = var.resource_group_name
  short_name          = substr("${var.project_name}${var.environment}", 0, 12)

  email_receiver {
    name          = "primary-email"
    email_address = var.alert_email
  }

  dynamic "sms_receiver" {
    for_each = var.alert_sms != null ? [var.alert_sms] : []

    content {
      name         = "primary-sms"
      country_code = sms_receiver.value.country_code
      phone_number = sms_receiver.value.phone_number
    }
  }

  tags = local.tags
}

# ------------------------------------------------------------------------------
# Consumption Budget — Cost Anomaly Alert
# ------------------------------------------------------------------------------

resource "azurerm_consumption_budget_resource_group" "this" {
  name              = "${local.name_prefix}-monthly-budget"
  resource_group_id = data.azurerm_resource_group.this.id

  amount     = var.monthly_budget
  time_grain = "Monthly"

  time_period {
    start_date = formatdate("YYYY-MM-01'T'00:00:00Z", timestamp())
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThanOrEqualTo"
    threshold_type = "Actual"

    contact_groups = [azurerm_monitor_action_group.this.id]
    contact_emails = [var.alert_email]
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThanOrEqualTo"
    threshold_type = "Actual"

    contact_groups = [azurerm_monitor_action_group.this.id]
    contact_emails = [var.alert_email]
  }

  lifecycle {
    ignore_changes = [
      time_period,
    ]
  }

  tags = local.tags
}

# ------------------------------------------------------------------------------
# Scheduled Query Rule Alert — Pipeline Failure Detection
# ------------------------------------------------------------------------------

resource "azurerm_monitor_scheduled_query_rules_alert_v2" "pipeline_failures" {
  name                = "${local.name_prefix}-pipeline-failure-alert"
  location            = var.location
  resource_group_name = var.resource_group_name
  description         = "Alerts when data pipeline errors are detected in Log Analytics."

  evaluation_frequency = "PT5M"
  window_duration      = "PT15M"
  severity             = 2
  scopes               = [azurerm_log_analytics_workspace.this.id]

  criteria {
    query = <<-KUSTO
      let pipeline_errors = union withsource=SourceTable *
      | where TimeGenerated > ago(15m)
      | where Level == "Error" or severityLevel >= 3
      | where Category has_any ("Pipeline", "DataFactory", "Databricks", "Synapse")
         or OperationName has_any ("PipelineRun", "ActivityRun")
      | where Status == "Failed" or ResultType == "Failed"
      | project TimeGenerated, Category, OperationName, Message = coalesce(Message, ResultDescription, "No message"),
                ResourceId, CorrelationId;
      pipeline_errors
      | summarize ErrorCount = count(), LatestError = max(TimeGenerated) by Category, OperationName
    KUSTO

    time_aggregation_method = "Count"
    operator                = "GreaterThan"
    threshold               = 0

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  auto_mitigation_enabled = true

  action {
    action_groups = [azurerm_monitor_action_group.this.id]
  }

  tags = local.tags
}
