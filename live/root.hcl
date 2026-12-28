locals {
  account  = yamldecode(file(find_in_parent_folders("account.yaml")))
  settings = yamldecode(file("${get_parent_terragrunt_dir()}/settings.yaml"))

  # Drop the generated folder name, so state keys follow the account and unit only.
  state_key = replace(path_relative_to_include(), ".terragrunt-stack/", "")
}

# The pipeline's own role reads and writes state. The bucket is created by hand,
# see the README.
remote_state {
  backend = "s3"

  config = {
    bucket       = local.settings.state_bucket
    key          = "${local.state_key}/terraform.tfstate"
    region       = local.settings.home_region
    encrypt      = true
    use_lockfile = true
  }

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
}

# Every unit runs in the account whose folder it is in.
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<-EOF
    provider "aws" {
      region              = "${local.settings.home_region}"
      allowed_account_ids = ["${local.account.id}"]

      assume_role {
        role_arn = "arn:aws:iam::${local.account.id}:role/${get_env("PLATFORM_ROLE", "platform-plan")}"
      }

      default_tags {
        tags = {
          managed-by = "platform"
          account    = "${local.account.name}"
        }
      }
    }
  EOF
}
