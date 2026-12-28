variable "permission_sets" {
  description = "Permission sets by name."
  type = map(object({
    description               = string
    session_duration          = optional(string, "PT4H")
    managed_policies          = optional(set(string), [])
    customer_managed_policies = optional(set(string), [])
    inline_policy             = optional(string)
  }))
}

variable "owner" {
  description = "Repository that owns the sets. IAM policies use this tag to keep two owners apart."
  type        = string
}
