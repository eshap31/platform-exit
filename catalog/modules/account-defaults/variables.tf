variable "account_alias" {
  description = "Sign-in alias. It has to be unique across all of AWS."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9]|-[a-z0-9]){2,62}$", var.account_alias)) && length(var.account_alias) <= 63
    error_message = "account_alias must be 3 to 63 lowercase letters, digits and single hyphens."
  }
}

variable "budget_usd" {
  description = "Monthly budget in US dollars."
  type        = number
}

variable "budget_alert_percent" {
  description = "Share of the budget at which the alert is sent, for actual and for forecasted cost."
  type        = number
}

variable "budget_alert_emails" {
  description = "Who receives the budget alerts."
  type        = set(string)

  validation {
    condition     = length(var.budget_alert_emails) >= 1 && length(var.budget_alert_emails) <= 10
    error_message = "AWS needs 1 to 10 addresses for an alert."
  }
}
