variable "regions" {
  description = "Regions whose CloudWatch log groups are forwarded."
  type        = set(string)
}

variable "log_archive_account_id" {
  type = string
}

variable "excluded_log_groups" {
  description = "Log groups that stay in the account."
  type        = list(string)
  default     = []
}
