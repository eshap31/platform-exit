locals {
  # The platform account is a delegated administrator, not the management account.
  call_as = "DELEGATED_ADMIN"

  # A Lambda function's code has to be in a bucket in the function's own region.
  uploads = {
    for pair in setproduct(keys(var.functions), var.regions) :
    "${pair[0]}/${pair[1]}" => { function = pair[0], region = pair[1] }
  }
  function_keys = { for name, hash in var.functions : name => "${var.name}/${name}-${hash}.zip" }

  # The template finds its code through these parameters.
  function_parameters = length(var.functions) == 0 ? {} : merge(
    { ArtifactBucketPrefix = var.artifact_bucket_prefix },
    { for name, key in local.function_keys : "${name}CodeKey" => key },
  )
}

data "aws_region" "current" {}

data "archive_file" "function" {
  for_each         = var.functions
  type             = "zip"
  source_dir       = "${var.functions_dir}/${each.key}"
  output_path      = "${path.root}/.build/${each.key}.zip"
  output_file_mode = "0644"
}

# The key holds the hash of the source, so new code is a new object and a change
# to the stack set.
resource "aws_s3_object" "function" {
  for_each = local.uploads
  region   = each.value.region
  bucket   = "${var.artifact_bucket_prefix}-${each.value.region}"
  key      = local.function_keys[each.value.function]
  source   = data.archive_file.function[each.value.function].output_path

  lifecycle {
    create_before_destroy = true
  }
}

# From S3, because a template in the request itself is limited to 51,200 bytes.
resource "aws_s3_object" "template" {
  bucket  = "${var.artifact_bucket_prefix}-${data.aws_region.current.region}"
  key     = "${var.name}/template-${sha256(var.template)}"
  content = var.template

  lifecycle {
    create_before_destroy = true
  }
}

# AWS Organizations manages this stack set, so an account that joins a target OU
# gets its stacks without a pipeline run.
resource "aws_cloudformation_stack_set" "this" {
  name             = var.name
  permission_model = "SERVICE_MANAGED"
  call_as          = local.call_as
  template_url     = "https://${aws_s3_object.template.bucket}.s3.${data.aws_region.current.region}.amazonaws.com/${aws_s3_object.template.key}"
  parameters       = merge(var.parameters, local.function_parameters)
  capabilities     = ["CAPABILITY_NAMED_IAM"]

  auto_deployment {
    enabled                          = true
    retain_stacks_on_account_removal = !var.delete_on_removal
  }

  managed_execution {
    active = true
  }

  operation_preferences {
    failure_tolerance_count = var.failures_allowed
    max_concurrent_count    = var.failures_allowed + 1
  }

  lifecycle {
    precondition {
      condition     = length(local.unknown) == 0
      error_message = "No such OU: ${join(", ", local.unknown)}"
    }
  }

  depends_on = [aws_s3_object.function]
}

import {
  for_each = var.adopt ? toset(["this"]) : toset([])
  to       = aws_cloudformation_stack_instances.this[0]
  id       = "${var.name},${local.call_as},OU"
}

resource "aws_cloudformation_stack_instances" "this" {
  count          = length(var.ous) > 0 ? 1 : 0
  stack_set_name = aws_cloudformation_stack_set.this.name
  call_as        = local.call_as
  regions        = var.regions
  retain_stacks  = !var.delete_on_removal

  deployment_targets {
    organizational_unit_ids = [for path in var.ous : local.ous[path] if contains(keys(local.ous), path)]
  }

  operation_preferences {
    failure_tolerance_count = var.failures_allowed
    max_concurrent_count    = var.failures_allowed + 1
  }
}
