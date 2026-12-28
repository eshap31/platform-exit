mock_provider "aws" {
  mock_data "aws_ssoadmin_instances" {
    defaults = { arns = ["arn:aws:sso:::instance/ssoins-1234567890abcdef"], identity_store_ids = ["d-1234567890"] }
  }
  mock_data "aws_organizations_organizational_units" {
    defaults = { children = [{ id = "ou-abcd-11111111", name = "workloads", arn = "a" }, { id = "ou-abcd-22222222", name = "infrastructure", arn = "b" }] }
  }
  mock_data "aws_organizations_organization" {
    defaults = {
      roots = [{ id = "r-abcd", arn = "a", name = "Root", policy_types = [] }]
      accounts = [
        { arn = "a", email = "a", id = "000000000004", joined_method = "", joined_timestamp = "", name = "payments-dev", state = "ACTIVE", status = "ACTIVE" },
        { arn = "a", email = "a", id = "000000000005", joined_method = "", joined_timestamp = "", name = "payments-prod", state = "ACTIVE", status = "ACTIVE" },
        { arn = "a", email = "a", id = "000000000006", joined_method = "", joined_timestamp = "", name = "new", state = "ACTIVE", status = "ACTIVE" },
      ]
    }
  }
  mock_data "aws_organizations_organizational_unit_descendant_accounts" {
    defaults = { accounts = [
      { arn = "a", email = "a", id = "000000000004", joined_method = "", joined_timestamp = "", name = "payments-dev", state = "ACTIVE", status = "ACTIVE" },
      { arn = "a", email = "a", id = "000000000005", joined_method = "", joined_timestamp = "", name = "payments-prod", state = "ACTIVE", status = "ACTIVE" },
      { arn = "a", email = "a", id = "000000000006", joined_method = "", joined_timestamp = "", name = "new", state = "ACTIVE", status = "ACTIVE" },
    ] }
  }
  mock_data "aws_identitystore_groups" {
    defaults = { groups = [
      { identity_store_id = "d-1234567890", display_name = "payments-dev-developers", group_id = "f81d4fae-7dec-11d0-a765-00a0c91e6bf1", description = "", external_ids = [] },
      { identity_store_id = "d-1234567890", display_name = "payments-prod-developers", group_id = "f81d4fae-7dec-11d0-a765-00a0c91e6bf2", description = "", external_ids = [] },
    ] }
  }
}

variables {
  default = { ous = ["workloads"], group = "{account}-developers", permission_sets = ["Developer"] }
  permission_set_arns = {
    Developer         = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdef"
    PaymentsDeveloper = "arn:aws:sso:::permissionSet/ssoins-1234567890abcdef/ps-1234567890abcdee"
  }
}

run "default_exception_and_missing_group" {
  command = plan
  variables {
    exceptions = { payments-prod = { permission_sets = ["Developer", "PaymentsDeveloper"] } }
  }
  assert {
    condition = toset(keys(aws_ssoadmin_account_assignment.this)) == toset([
      "payments-dev/Developer/payments-dev-developers",
      "payments-prod/Developer/payments-prod-developers",
      "payments-prod/PaymentsDeveloper/payments-prod-developers",
    ])
    error_message = "generic set by default, the exception's own list, and no grant for the account without a group"
  }
  expect_failures = [check.groups_exist]
}

run "no_access" {
  command = plan
  variables {
    exceptions = { payments-dev = { permission_sets = [] }, new = { groups = ["payments-dev-developers"] } }
  }
  assert {
    condition     = toset(keys(aws_ssoadmin_account_assignment.this)) == toset(["payments-prod/Developer/payments-prod-developers", "new/Developer/payments-dev-developers"])
    error_message = "an empty list means no access, and another account's group can be named"
  }
}

run "misspelled_exception" {
  command = plan
  variables {
    exceptions = { paymnts-dev = { permission_sets = [] }, new = { permission_sets = [] } }
  }
  expect_failures = [terraform_data.valid]
}
