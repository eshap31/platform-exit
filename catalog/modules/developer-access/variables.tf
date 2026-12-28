variable "default" {
  description = "What every account in these top-level OUs gets. {account} in the group name stands for the account's name."
  type = object({
    ous             = set(string)
    group           = string
    permission_sets = set(string)
  })

  validation {
    condition     = strcontains(var.default.group, "{account}")
    error_message = "The default group must contain {account}, or one group would get every account."
  }
}

variable "exceptions" {
  description = "Accounts that differ, by name. What an exception leaves out comes from the default."
  type = map(object({
    groups          = optional(set(string))
    permission_sets = optional(set(string))
  }))
  default = {}
}

variable "permission_set_arns" {
  type = map(string)
}
