mock_provider "aws" {
  mock_data "aws_organizations_organization" {
    defaults = { roots = [{ id = "r-abcd", arn = "a", name = "Root", policy_types = [] }] }
  }
  mock_data "aws_region" {
    defaults = { region = "eu-west-1" }
  }
}

run "every_account_gets_the_roles" {
  command = plan
  variables {
    pipeline_account_id = "000000000003"
  }
  assert {
    condition     = aws_cloudformation_stack_instances.this.deployment_targets[0].organizational_unit_ids == toset(["r-abcd"])
    error_message = "expected the root of the organization as the only target"
  }
  assert {
    condition     = aws_cloudformation_stack_set.this.auto_deployment[0].enabled
    error_message = "new accounts must get the roles without a run"
  }
}

run "pipeline_account_is_an_account_id" {
  command = plan
  variables {
    pipeline_account_id = "platform"
  }
  expect_failures = [var.pipeline_account_id]
}
