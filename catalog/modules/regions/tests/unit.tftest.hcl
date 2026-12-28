mock_provider "aws" {
  mock_data "aws_regions" {
    defaults = { names = ["eu-west-1", "us-east-1"] }
  }
}

override_resource {
  target = terraform_data.default_vpc_removed
}

run "opt_in_regions_are_enabled_and_cleaned" {
  command = plan
  variables {
    opt_in_regions = ["eu-south-2"]
    role_arn       = "arn:aws:iam::000000000005:role/platform-apply"
  }
  assert {
    condition     = keys(aws_account_region.this) == ["eu-south-2"]
    error_message = "expected one opt-in region"
  }
  assert {
    condition     = toset(keys(terraform_data.default_vpc_removed)) == toset(["eu-south-2", "eu-west-1", "us-east-1"])
    error_message = "expected default and opt-in regions"
  }
}

run "cleanup_can_be_turned_off" {
  command = plan
  variables {
    delete_default_vpcs = false
    role_arn            = "arn:aws:iam::000000000005:role/platform-apply"
  }
  assert {
    condition     = length(terraform_data.default_vpc_removed) == 0
    error_message = "expected no deletions"
  }
}
