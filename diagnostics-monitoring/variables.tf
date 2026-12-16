variable "subscription_id" {
  description = "Subscription that contains the Databricks workspaces."
  type        = string
}

variable "workspaces" {
  description = "Databricks workspaces to configure, keyed by a label of your choice."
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
  description = "Set to true when the diagnostic setting already exists on the workspaces, so Terraform imports and modifies it. Set back to false after the first successful apply."
  type        = bool
  default     = false
}

variable "log_categories" {
  description = "Log categories to enable. Leave empty to enable every supported category."
  type        = list(string)
  default     = []
}

variable "log_analytics_workspace_id" {
  type    = string
  default = null
}

variable "storage_account_id" {
  type    = string
  default = null
}

variable "eventhub_authorization_rule_id" {
  type    = string
  default = null
}

variable "eventhub_name" {
  type    = string
  default = null
}
