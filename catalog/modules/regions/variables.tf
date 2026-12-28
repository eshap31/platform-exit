variable "opt_in_regions" {
  description = "Opt-in regions to enable. Taking one off the list leaves it enabled."
  type        = set(string)
  default     = []
}

variable "delete_default_vpcs" {
  description = "Delete the unused default VPC in every enabled region."
  type        = bool
  default     = true
}

variable "role_arn" {
  description = "Role the deletion script assumes, the same one as the provider."
  type        = string
}
