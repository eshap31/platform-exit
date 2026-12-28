locals {
  account  = yamldecode(file("account.yaml"))
  settings = yamldecode(file(find_in_parent_folders("settings.yaml")))
  rings    = yamldecode(file(find_in_parent_folders("rings.yaml")))

  # <Name>.json next to <Name>.yaml is that set's inline policy.
  inline_policies = {
    for path in mark_glob_as_read("${get_terragrunt_dir()}/permission-sets/*.json") :
    trimsuffix(basename(path), ".json") => jsonencode(jsondecode(file(path)))
  }

  permission_sets = {
    for path in mark_glob_as_read("${get_terragrunt_dir()}/permission-sets/*.yaml") :
    trimsuffix(basename(path), ".yaml") => merge(
      yamldecode(file(path)),
      { inline_policy = lookup(local.inline_policies, trimsuffix(basename(path), ".yaml"), null) },
    )
  }

  # Stop on a policy file that matches no permission set.
  unmatched = setsubtract(keys(local.inline_policies), keys(local.permission_sets))
  check     = length(local.unmatched) == 0 ? true : tobool("No permission set for: ${join(", ", local.unmatched)}")

  # Every account but this one, which can't be moved between OUs.
  accounts = {
    for path in mark_glob_as_read("${get_terragrunt_dir()}/../*/account.yaml") :
    basename(dirname(path)) => {
      id     = yamldecode(file(path)).id
      email  = yamldecode(file(path)).email
      ou     = yamldecode(file(path)).ou
      status = try(yamldecode(file(path)).status, "active")
    } if basename(dirname(path)) != "management"
  }
}

stack "baseline" {
  source = "git::https://github.com/eshap31/platform-exit.git//catalog/stacks/management-account?ref=${local.rings[local.account.ring]}"
  path   = "baseline"

  enabled = local.account.id != null

  values = {
    account             = local.account
    accounts            = local.accounts
    pipeline_account_id = local.settings.platform_account_id
    permission_sets     = local.permission_sets
    owner               = local.settings.permission_set_owner
    user_access         = try(local.account.user_access, {})
  }
}
