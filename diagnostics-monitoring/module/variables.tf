variable "workspaces" {
  description = <<-EOT
    Databricks workspaces to configure. The map key is any stable label you choose.
    log_categories is an optional per-workspace override of var.log_categories.
  EOT
  type = map(object({
    name                = string
    resource_group_name = string
    log_categories      = optional(list(string))
  }))
}

variable "diagnostic_setting_name" {
  description = "Name of the diagnostic setting created on each workspace."
  type        = string
  default     = "databricks-diagnostics"
}

variable "log_categories" {
  description = "Log categories to enable, e.g. [\"clusters\", \"jobs\", \"notebook\"]. Leave empty to enable every category the workspace supports."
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
