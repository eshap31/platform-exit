variable "pipeline_account_id" {
  description = "Account that holds the pipeline-plan and pipeline-apply roles."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.pipeline_account_id))
    error_message = "pipeline_account_id must be 12 digits."
  }
}
