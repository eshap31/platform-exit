mock_provider "aws" {
  mock_resource "aws_ssoadmin_permission_set" {
    defaults = { arn = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdef" }
  }
  mock_data "aws_ssoadmin_instances" {
    defaults = { arns = ["arn:aws:sso:::instance/ssoins-1234567890abcdef"], identity_store_ids = ["d-1234567890"] }
  }
  mock_data "aws_identitystore_group" {
    defaults = { group_id = "f81d4fae-7dec-11d0-a765-00a0c91e6bf6" }
  }
}

variables {
  owner = "platform"
}

run "attachments" {
  command = plan
  variables {
    permission_sets = {
      ReadOnly = { description = "Read", managed_policies = ["ReadOnlyAccess"] }
      Deploy   = { description = "Deploy", customer_managed_policies = ["deploy"], inline_policy = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
    }
  }
  assert {
    condition     = length(aws_ssoadmin_managed_policy_attachment.this) == 1 && length(aws_ssoadmin_customer_managed_policy_attachment.this) == 1 && length(aws_ssoadmin_permission_set_inline_policy.this) == 1
    error_message = "wrong attachments"
  }
}
