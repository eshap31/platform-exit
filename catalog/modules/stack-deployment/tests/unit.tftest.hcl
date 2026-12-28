mock_provider "archive" {}
mock_provider "aws" {
  mock_data "aws_organizations_organization" {
    defaults = { roots = [{ id = "r-abcd", arn = "a", name = "Root", policy_types = [] }] }
  }
  mock_data "aws_organizations_organizational_units" {
    defaults = { children = [{ id = "ou-abcd-11111111", name = "workloads", arn = "a" }] }
  }
  mock_data "aws_region" {
    defaults = { region = "eu-west-1" }
  }
}

variables {
  name                   = "alarms"
  template               = "Resources: {}"
  regions                = ["eu-west-1", "us-east-1"]
  ous                    = ["workloads"]
  artifact_bucket_prefix = "artifacts"
}

run "ou_and_later_accounts" {
  command = plan
  assert {
    condition     = aws_cloudformation_stack_instances.this[0].deployment_targets[0].organizational_unit_ids == toset(["ou-abcd-11111111"])
    error_message = "the target must be the OU itself"
  }
  assert {
    condition     = aws_cloudformation_stack_set.this.auto_deployment[0].enabled
    error_message = "new accounts must be picked up"
  }
  assert {
    condition     = aws_cloudformation_stack_instances.this[0].retain_stacks && aws_cloudformation_stack_set.this.auto_deployment[0].retain_stacks_on_account_removal
    error_message = "stacks must survive a change of targets unless asked otherwise"
  }
}

run "code_is_uploaded_per_region" {
  command = plan
  variables {
    functions     = { Notify = "abc" }
    functions_dir = "/tmp"
  }
  assert {
    condition     = length(aws_s3_object.function) == 2
    error_message = "one upload per region"
  }
  assert {
    condition     = aws_cloudformation_stack_set.this.parameters["NotifyCodeKey"] == "alarms/Notify-abc.zip"
    error_message = "the template must get the key of the code"
  }
}

run "unknown_ou" {
  command = plan
  variables {
    ous = ["nope"]
  }
  expect_failures = [aws_cloudformation_stack_set.this]
}
