variable "accounts" {
  description = "Member accounts by name. Accounts with the same ou share it."
  type = map(object({
    id     = optional(string)
    email  = string
    ou     = string
    status = optional(string, "active")
  }))

  validation {
    condition     = alltrue([for a in values(var.accounts) : length(split("/", a.ou)) <= 5])
    error_message = "ou can be at most five levels deep, which is the AWS limit."
  }

  validation {
    condition     = alltrue([for a in values(var.accounts) : contains(["active", "closing"], a.status)])
    error_message = "status must be active or closing."
  }
}

variable "suspended_ou" {
  description = "OU for accounts that are being closed."
  type        = string
  default     = "suspended"
}
