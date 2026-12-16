###############################################################################
# Azure Databricks - Diagnostic Settings for one or more workspaces
#
# - Creates diagnostic settings, or takes over and modifies existing ones
#   (set import_existing = true, see the "import" block below).
# - Sends logs to Log Analytics, a Storage Account, and/or an Event Hub.
# - Enables all log categories the workspace supports, unless you list them.
#
# Requires: Terraform >= 1.7, azurerm >= 4.0, Premium-tier workspaces.
###############################################################################

terraform {
  required_version = ">= 1.7.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

###############################################################################
# Variables
###############################################################################

variable "subscription_id" {
  description = "Subscription that contains the Databricks workspaces."
  type        = string
}

variable "workspaces" {
  description = <<-EOT
    Workspaces to configure. The map key is any stable label you choose.
    log_categories is an optional per-workspace override of var.log_categories.
  EOT
  type = map(object({
    name                = string
    resource_group_name = string
    log_categories      = optional(list(string))
  }))
}

variable "diagnostic_setting_name" {
  description = "Name of the diagnostic setting. To modify an existing setting, this must match its current name."
  type        = string
  default     = "databricks-diagnostics"
}

variable "import_existing" {
  description = "Set to true when the diagnostic setting already exists on the workspaces, so Terraform imports and modifies it instead of failing with 'already exists'. Set back to false after the first successful apply."
  type        = bool
  default     = false
}

variable "log_categories" {
  description = "Log categories to enable, e.g. [\"clusters\", \"jobs\", \"notebook\", \"accounts\"]. Leave empty to enable every category the workspace supports."
  type        = list(string)
  default     = []
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the Log Analytics workspace destination (optional)."
  type        = string
  default     = null
}

variable "storage_account_id" {
  description = "Resource ID of the Storage Account destination (optional)."
  type        = string
  default     = null
}

variable "eventhub_authorization_rule_id" {
  description = "Resource ID of the Event Hub namespace authorization rule (optional)."
  type        = string
  default     = null
}

variable "eventhub_name" {
  description = "Event Hub name. Only used with eventhub_authorization_rule_id."
  type        = string
  default     = null
}

###############################################################################
# Lookups
###############################################################################

data "azurerm_databricks_workspace" "this" {
  for_each = var.workspaces

  name                = each.value.name
  resource_group_name = each.value.resource_group_name
}

# Discover which log categories each workspace supports
data "azurerm_monitor_diagnostic_categories" "this" {
  for_each = var.workspaces

  resource_id = data.azurerm_databricks_workspace.this[each.key].id
}

locals {
  # Precedence: per-workspace override > var.log_categories > all supported
  log_categories = {
    for key, ws in var.workspaces : key => toset(
      ws.log_categories != null ? ws.log_categories : (
        length(var.log_categories) > 0
        ? var.log_categories
        : data.azurerm_monitor_diagnostic_categories.this[key].log_category_types
      )
    )
  }

  # Built from plain strings so the import IDs are known at plan time
  workspace_ids = {
    for key, ws in var.workspaces : key =>
    "/subscriptions/${var.subscription_id}/resourceGroups/${ws.resource_group_name}/providers/Microsoft.Databricks/workspaces/${ws.name}"
  }
}

###############################################################################
# Import existing diagnostic settings (only when import_existing = true)
###############################################################################

import {
  for_each = var.import_existing ? var.workspaces : {}

  to = azurerm_monitor_diagnostic_setting.databricks[each.key]
  id = "${local.workspace_ids[each.key]}|${var.diagnostic_setting_name}"
}

###############################################################################
# Diagnostic settings
###############################################################################

resource "azurerm_monitor_diagnostic_setting" "databricks" {
  for_each = var.workspaces

  name               = var.diagnostic_setting_name
  target_resource_id = data.azurerm_databricks_workspace.this[each.key].id

  log_analytics_workspace_id     = var.log_analytics_workspace_id
  storage_account_id             = var.storage_account_id
  eventhub_authorization_rule_id = var.eventhub_authorization_rule_id
  eventhub_name                  = var.eventhub_authorization_rule_id != null ? var.eventhub_name : null

  dynamic "enabled_log" {
    for_each = local.log_categories[each.key]

    content {
      category = enabled_log.value
    }
  }

  lifecycle {
    precondition {
      condition = anytrue([
        var.log_analytics_workspace_id != null,
        var.storage_account_id != null,
        var.eventhub_authorization_rule_id != null,
      ])
      error_message = "Set at least one destination: log_analytics_workspace_id, storage_account_id, or eventhub_authorization_rule_id."
    }

    precondition {
      condition     = lower(data.azurerm_databricks_workspace.this[each.key].sku) == "premium"
      error_message = "Workspace '${each.value.name}' is not Premium tier. Databricks diagnostic logs require the Premium SKU."
    }

    precondition {
      condition = length(setsubtract(
        local.log_categories[each.key],
        data.azurerm_monitor_diagnostic_categories.this[each.key].log_category_types
      )) == 0
      error_message = "Workspace '${each.value.name}' does not support one or more of the requested log categories."
    }
  }
}

###############################################################################
# Outputs
###############################################################################

output "diagnostic_setting_ids" {
  description = "Diagnostic setting resource IDs, keyed by workspace label."
  value       = { for key, ds in azurerm_monitor_diagnostic_setting.databricks : key => ds.id }
}

output "enabled_log_categories" {
  description = "Log categories enabled on each workspace."
  value       = { for key, cats in local.log_categories : key => sort(tolist(cats)) }
}

output "supported_log_categories" {
  description = "All log categories each workspace supports (useful for choosing log_categories)."
  value = {
    for key, c in data.azurerm_monitor_diagnostic_categories.this : key => sort(tolist(c.log_category_types))
  }
}

###############################################################################
# Example terraform.tfvars
###############################################################################
#
# subscription_id         = "00000000-0000-0000-0000-000000000000"
# diagnostic_setting_name = "databricks-diagnostics"
# import_existing         = true   # the setting already exists; modify it
#
# workspaces = {
#   dev = {
#     name                = "dbw-dev-001"
#     resource_group_name = "rg-data-dev"
#   }
#   prod = {
#     name                = "dbw-prod-001"
#     resource_group_name = "rg-data-prod"
#     log_categories      = ["accounts", "clusters", "jobs", "notebook", "secrets", "unityCatalog", "workspace"]
#   }
# }
#
# log_analytics_workspace_id = "/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.OperationalInsights/workspaces/<law-name>"
# storage_account_id         = null
#
# # Optional Event Hub destination
# # eventhub_authorization_rule_id = "/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.EventHub/namespaces/<ns>/authorizationRules/RootManageSharedAccessKey"
# # eventhub_name                  = "databricks-logs"
