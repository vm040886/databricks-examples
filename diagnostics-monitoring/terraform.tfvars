subscription_id         = "00000000-0000-0000-0000-000000000000"
diagnostic_setting_name = "databricks-diagnostics"
import_existing         = true # the setting already exists; modify it

workspaces = {
  dev = {
    name                = "dbw-dev-001"
    resource_group_name = "rg-data-dev"
  }
  prod = {
    name                = "dbw-prod-001"
    resource_group_name = "rg-data-prod"
    log_categories      = ["accounts", "clusters", "jobs", "notebook", "secrets", "unityCatalog", "workspace"]
  }
}

log_analytics_workspace_id = "/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.OperationalInsights/workspaces/<law-name>"

# Optional additional destinations
# storage_account_id             = "/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.Storage/storageAccounts/<name>"
# eventhub_authorization_rule_id = "/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.EventHub/namespaces/<ns>/authorizationRules/RootManageSharedAccessKey"
# eventhub_name                  = "databricks-logs"
