mock_provider "aws" {
  mock_data "aws_organizations_organization" {
    defaults = { roots = [{ id = "r-abcd", arn = "a", name = "Root", policy_types = [] }] }
  }
  mock_data "aws_organizations_organizational_units" {
    defaults = { children = [] }
  }
  mock_resource "aws_organizations_account" {
    defaults = { id = "123456789012" }
  }
  mock_resource "aws_organizations_organizational_unit" {
    defaults = { id = "ou-abcd-12345678" }
  }
}

run "accounts_and_ous" {
  command = plan
  variables {
    accounts = {
      payments-prod  = { email = "a@example.com", ou = "workloads/prod/payments" }
      payments-tools = { email = "b@example.com", ou = "workloads/prod/payments" }
      old            = { email = "c@example.com", ou = "workloads/nonprod/old", status = "closing" }
    }
  }
  assert {
    condition     = keys(aws_organizations_organizational_unit.level_3) == ["workloads/prod/payments"]
    error_message = "accounts with the same path share one OU, and a closing account leaves its own"
  }
  assert {
    condition     = toset(keys(aws_organizations_organizational_unit.level_1)) == toset(["suspended", "workloads"])
    error_message = "the suspended OU always exists"
  }
}

run "too_deep" {
  command = plan
  variables {
    accounts = { x = { email = "a@example.com", ou = "a/b/c/d/e/f" } }
  }
  expect_failures = [var.accounts]
}

run "unknown_status" {
  command = plan
  variables {
    accounts = { x = { email = "a@example.com", ou = "a", status = "closed" } }
  }
  expect_failures = [var.accounts]
}
