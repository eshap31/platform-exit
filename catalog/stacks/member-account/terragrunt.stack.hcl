locals {
  # The inputs an account can override, with their defaults.
  defaults = {
    account-defaults = {
      account_alias        = "${values.alias_prefix}-${values.account.name}"
      budget_usd           = 100
      budget_alert_percent = 80
      budget_alert_emails  = values.budget_alert_emails
    }
    regions = {
      opt_in_regions      = ["il-central-1"]
      delete_default_vpcs = true
    }
    log-forwarding = {
      regions             = ["eu-west-1", "us-east-1", "il-central-1"]
      excluded_log_groups = []
    }
  }

  overrides = try(values.overrides.baseline, {})

  # Stop on a unit or input that this stack does not know.
  unknown = concat(
    [for unit in keys(local.overrides) : unit if !contains(keys(local.defaults), unit)],
    flatten([
      for unit, o in local.overrides : [
        for input in keys(try(o.inputs, {})) : "${unit}.${input}"
        if !contains(keys(try(local.defaults[unit], {})), input)
      ]
    ]),
  )
  check = length(local.unknown) == 0 ? true : tobool("Unknown overrides: ${join(", ", local.unknown)}")
}

unit "account-defaults" {
  source = "../..//units/account-defaults"
  path   = "account-defaults"

  update_source_with_cas = true

  enabled = try(local.overrides["account-defaults"].enabled, true)

  values = {
    config = merge(
      local.defaults["account-defaults"],
      try(local.overrides["account-defaults"].inputs, {}),
    )
  }
}

unit "regions" {
  source = "../..//units/regions"
  path   = "regions"

  update_source_with_cas = true

  enabled = try(local.overrides.regions.enabled, true)

  values = {
    account_id = values.account.id
    config = merge(
      local.defaults.regions,
      try(local.overrides.regions.inputs, {}),
    )
  }
}

unit "log-forwarding" {
  source = "../..//units/log-forwarding"
  path   = "log-forwarding"

  update_source_with_cas = true

  enabled = try(local.overrides["log-forwarding"].enabled, true)

  values = {
    log_archive_account_id = values.log_archive_account_id
    wait_for_regions       = try(local.overrides.regions.enabled, true)
    config = merge(
      local.defaults["log-forwarding"],
      try(local.overrides["log-forwarding"].inputs, {}),
    )
  }
}
