locals {
  # Per account: the default entries, each merged with the account's own entry
  # of the same name. Fields the account leaves out keep their default. Nobody
  # has access to an account that is being closed.
  entries = {
    for name, account in values.accounts : name => {
      for entry in setunion(keys(values.default_access[name]), keys(try(account.access, {}))) :
      entry => merge(try(values.default_access[name][entry], {}), try(account.access[entry], {}))
      if try(account.status, "active") != "closing"
    }
  }

  # Stop on a misspelled or missing field.
  invalid = flatten([
    for name, entries in local.entries : [
      for entry, e in entries : "${name}.${entry}"
      if join(",", sort(keys(e))) != "groups,permission_sets"
    ]
  ])
  check = length(local.invalid) == 0 ? true : tobool("Access entries need exactly groups and permission_sets: ${join(", ", local.invalid)}")

  # Stop on a permission set that has no file.
  undefined = setsubtract(
    flatten([for entries in local.entries : [for e in entries : try(e.permission_sets, [])]]),
    keys(values.permission_sets),
  )
  check_sets = length(local.undefined) == 0 ? true : tobool("Permission sets without a file: ${join(", ", local.undefined)}")

  # The account-access unit takes permission set => groups.
  access = {
    for name, entries in local.entries : name => {
      account_id = values.accounts[name].id
      access = {
        for set in distinct(flatten([for e in entries : try(e.permission_sets, [])])) :
        set => sort(distinct(flatten([for e in entries : try(e.groups, []) if contains(try(e.permission_sets, []), set)])))
      }
    }
  }
}

unit "account-defaults" {
  source = "../..//units/account-defaults"
  path   = "account-defaults"

  update_source_with_cas = true

  values = {
    config = {
      account_alias        = "${values.alias_prefix}-${values.account.name}"
      budget_usd           = 100
      budget_alert_percent = 80
      budget_alert_emails  = values.budget_alert_emails
    }
  }
}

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
  expansion {
    for_each = local.access
  }

  source = "../..//units/account-access"
  path   = "account-access/${each.key}"

  update_source_with_cas = true

  values = {
    permission_sets_path = "../../permission-sets"
    account_id           = each.value.account_id
    access               = each.value.access
    user_access          = {}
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
