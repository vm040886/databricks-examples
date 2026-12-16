###############################################################################
# Root configuration: calls the databricks-diagnostic-settings module
###############################################################################

terraform {
  required_version = ">= 1.7.0" # needed for for_each in import blocks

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

module "databricks_diagnostics" {
  source = "./modules/databricks-diagnostic-settings"

  workspaces              = var.workspaces
  diagnostic_setting_name = var.diagnostic_setting_name
  log_categories          = var.log_categories

  log_analytics_workspace_id     = var.log_analytics_workspace_id
  storage_account_id             = var.storage_account_id
  eventhub_authorization_rule_id = var.eventhub_authorization_rule_id
  eventhub_name                  = var.eventhub_name
}

# Import blocks are only allowed in the root module, so the takeover of
# existing diagnostic settings lives here rather than inside the module.
import {
  for_each = var.import_existing ? var.workspaces : {}

  to = module.databricks_diagnostics.azurerm_monitor_diagnostic_setting.this[each.key]
  id = "/subscriptions/${var.subscription_id}/resourceGroups/${each.value.resource_group_name}/providers/Microsoft.Databricks/workspaces/${each.value.name}|${var.diagnostic_setting_name}"
}

output "diagnostic_setting_ids" {
  value = module.databricks_diagnostics.diagnostic_setting_ids
}

output "enabled_log_categories" {
  value = module.databricks_diagnostics.enabled_log_categories
}

output "supported_log_categories" {
  value = module.databricks_diagnostics.supported_log_categories
}
