output "diagnostic_setting_ids" {
  description = "Diagnostic setting resource IDs, keyed by workspace label."
  value       = { for key, ds in azurerm_monitor_diagnostic_setting.this : key => ds.id }
}

output "enabled_log_categories" {
  description = "Log categories enabled on each workspace."
  value       = { for key, cats in local.log_categories : key => sort(tolist(cats)) }
}

output "supported_log_categories" {
  description = "All log categories each workspace supports."
  value = {
    for key, c in data.azurerm_monitor_diagnostic_categories.this : key => sort(tolist(c.log_category_types))
  }
}

