locals {
  # Stop on a permission set that has no file.
  undefined = setsubtract(keys(values.user_access), keys(values.permission_sets))
  check     = length(local.undefined) == 0 ? true : tobool("Permission sets without a file: ${join(", ", local.undefined)}")
}

unit "organization" {
  source = "../..//units/organization"
  path   = "organization"

  update_source_with_cas = true

  values = {
    accounts = values.accounts
  }
}

unit "access-roles" {
  source = "../..//units/access-roles"
  path   = "access-roles"

  update_source_with_cas = true

  values = {
    pipeline_account_id = values.pipeline_account_id
  }
}

unit "regions" {
  source = "../..//units/regions"
  path   = "regions"

  update_source_with_cas = true

  values = {
    account_id = values.account.id
    config     = { opt_in_regions = ["il-central-1"], delete_default_vpcs = true }
  }
}

# The delegated administrator can't manage access to this account, so its
# permission sets and grants run here.
unit "permission-sets" {
  source = "../..//units/permission-sets"
  path   = "permission-sets"

  update_source_with_cas = true

  values = {
    permission_sets = values.permission_sets
    owner           = values.owner
  }
}

unit "account-access" {
  source = "../..//units/account-access"
  path   = "account-access"

  update_source_with_cas = true

  values = {
    permission_sets_path = "../permission-sets"
    account_id           = values.account.id
    access               = {}
    user_access          = values.user_access
  }
}
