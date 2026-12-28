variable "regions" {
  description = "Regions that stacks go to. Lambda reads code only from its own region, so each gets a bucket."
  type        = set(string)
}

variable "bucket_prefix" {
  description = "Buckets are named <prefix>-<region>."
  type        = string
}
