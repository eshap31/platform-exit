variable "name" {
  description = "Name of the deployment and of its stack set."
  type        = string
}

variable "template" {
  description = "Content of the CloudFormation template."
  type        = string
}

variable "parameters" {
  description = "Template parameters. List all of them, also those with a default, or every plan shows a difference."
  type        = map(string)
  default     = {}
}

variable "regions" {
  type = set(string)
}

variable "ous" {
  description = "OU paths. An OU covers every account below it, also accounts that join later. Empty creates the stack set only."
  type        = set(string)
}

variable "functions" {
  description = "Hash of each Lambda source folder, by function name."
  type        = map(string)
  default     = {}
}

variable "functions_dir" {
  description = "Folder that holds one source folder per function."
  type        = string
  default     = null
}

variable "failures_allowed" {
  description = "Accounts per region that may fail before the rollout stops. StackSets works on one more account than this at a time."
  type        = number
  default     = 0
}

variable "delete_on_removal" {
  description = "Delete the stacks in an account or region that is no longer a target. Otherwise they keep running outside the stack set."
  type        = bool
  default     = false
}

variable "adopt" {
  description = "Take over the stack instances that the stack set already has."
  type        = bool
  default     = false
}

variable "artifact_bucket_prefix" {
  description = "Artifact buckets are named <prefix>-<region>."
  type        = string
}
