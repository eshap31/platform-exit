locals {
  account  = yamldecode(file("account.yaml"))
  settings = yamldecode(file(find_in_parent_folders("settings.yaml")))
  rings    = yamldecode(file(find_in_parent_folders("rings.yaml")))

  # Optional file, for accounts that differ from the catalog's defaults.
  overrides = read_terragrunt_config("overrides.hcl", { locals = { overrides = {} } }).locals.overrides
}

stack "baseline" {
  source = "git::https://github.com/eshap31/platform-exit.git//catalog/stacks/member-account?ref=${local.rings[local.account.ring]}"
  path   = "baseline"

  enabled = local.account.id != null

  values = {
    account                = local.account
    alias_prefix           = local.settings.organization
    budget_alert_emails    = local.settings.budget_alert_emails
    log_archive_account_id = local.settings.log_archive_account_id
    overrides              = local.overrides
  }
}
