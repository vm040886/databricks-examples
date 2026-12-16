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
}

resource "azurerm_monitor_diagnostic_setting" "this" {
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
