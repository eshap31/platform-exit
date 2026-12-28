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

  # The management account's access is handled in its own stack.
  accounts = {
    for path in mark_glob_as_read("${get_terragrunt_dir()}/../*/account.yaml") :
    basename(dirname(path)) => yamldecode(file(path))
    if yamldecode(file(path)).id != null && basename(dirname(path)) != "management"
  }

  # Rendered once per account, so group names can contain the account's name.
  default_access = {
    for name, account in local.accounts : name => yamldecode(
      templatefile("${get_terragrunt_dir()}/default-access.yaml.tftpl", { account = merge(account, { name = name }) })
    )
  }
}

stack "baseline" {
  source = "git::https://github.com/eshap31/platform-exit.git//catalog/stacks/identity-account?ref=${local.rings[local.account.ring]}"
  path   = "baseline"

  enabled = local.account.id != null

  values = {
    account             = local.account
    alias_prefix        = local.settings.organization
    budget_alert_emails = local.settings.budget_alert_emails
    permission_sets     = local.permission_sets
    owner               = local.settings.permission_set_owner
    accounts            = local.accounts
    default_access      = local.default_access
  }
}
