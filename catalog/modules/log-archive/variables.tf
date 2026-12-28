variable "organization_id" {
  type = string
}

variable "regions" {
  description = "Regions that send logs."
  type        = set(string)
}

variable "bucket_name" {
  description = "Existing central log bucket."
  type        = string
}

variable "kms_key_arn" {
  description = "Key that encrypts the bucket."
  type        = string
}
