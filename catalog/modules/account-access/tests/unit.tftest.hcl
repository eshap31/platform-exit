mock_provider "aws" {
  mock_data "aws_ssoadmin_instances" {
    defaults = { arns = ["arn:aws:sso:::instance/ssoins-1234567890abcdef"], identity_store_ids = ["d-1234567890"] }
  }
  mock_data "aws_identitystore_user" {
    defaults = { user_id = "f81d4fae-7dec-11d0-a765-00a0c91e6bf7" }
  }
  mock_data "aws_identitystore_group" {
    defaults = { group_id = "f81d4fae-7dec-11d0-a765-00a0c91e6bf6" }
  }
}

run "one_assignment_per_group" {
  command = plan
  variables {
    account_id          = "000000000005"
    access              = { ReadOnly = ["devs", "audit"], Admin = ["platform"] }
    permission_set_arns = { ReadOnly = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdef", Admin = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdee" }
  }
  assert {
    condition     = length(aws_ssoadmin_account_assignment.this) == 3
    error_message = "expected three assignments"
  }
}

run "users_for_management" {
  command = plan
  variables {
    account_id          = "000000000001"
    user_access         = { ManagementAdmin = ["dana"] }
    permission_set_arns = { ManagementAdmin = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdef" }
  }
  assert {
    condition     = length(aws_ssoadmin_account_assignment.user) == 1 && length(aws_ssoadmin_account_assignment.this) == 0
    error_message = "expected one user assignment"
  }
}
