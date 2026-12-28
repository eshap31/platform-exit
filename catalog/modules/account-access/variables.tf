variable "account_id" {
  type = string
}

variable "access" {
  description = "Identity Center group names by permission set name."
  type        = map(set(string))
  default     = {}
}

variable "user_access" {
  description = "User names by permission set name. For the management account, where AWS advises against groups."
  type        = map(set(string))
  default     = {}
}

variable "permission_set_arns" {
  type = map(string)
}
