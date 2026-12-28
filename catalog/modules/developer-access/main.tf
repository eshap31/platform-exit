data "aws_ssoadmin_instances" "this" {}

data "aws_organizations_organization" "this" {}

data "aws_organizations_organizational_units" "top" {
  parent_id = data.aws_organizations_organization.this.roots[0].id
}

# Every account below the OUs, as they are in AWS now.
data "aws_organizations_organizational_unit_descendant_accounts" "this" {
  for_each  = { for ou in data.aws_organizations_organizational_units.top.children : ou.name => ou.id if contains(var.default.ous, ou.name) }
  parent_id = each.value
}

data "aws_identitystore_groups" "this" {
  identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]
}

locals {
  all_names = [for a in data.aws_organizations_organization.this.accounts : a.name]
  group_ids = { for g in data.aws_identitystore_groups.this.groups : g.display_name => g.group_id }

  accounts = merge([
    for ou in data.aws_organizations_organizational_unit_descendant_accounts.this : {
      for a in ou.accounts : a.name => a.id if a.state == "ACTIVE"
    }
  ]...)

  access = {
    for name in keys(local.accounts) : name => {
      groups          = try(coalesce(var.exceptions[name].groups), [replace(var.default.group, "{account}", name)])
      permission_sets = try(coalesce(var.exceptions[name].permission_sets), var.default.permission_sets)
    }
  }

  grants = merge(flatten([
    for account, access in local.access : [
      for set in access.permission_sets : {
        for group in access.groups : "${account}/${set}/${group}" => { account = account, set = set, group = group }
      }
    ]
  ])...)

  missing_groups     = setsubtract([for g in values(local.grants) : g.group], keys(local.group_ids))
  unknown_exceptions = setsubtract(keys(var.exceptions), local.all_names)
  unknown_ous        = setsubtract(var.default.ous, [for ou in data.aws_organizations_organizational_units.top.children : ou.name])
}

resource "terraform_data" "valid" {
  lifecycle {
    precondition {
      condition     = length(local.unknown_exceptions) == 0
      error_message = "Exceptions for accounts that don't exist: ${join(", ", local.unknown_exceptions)}"
    }
    precondition {
      condition     = length(local.unknown_ous) == 0
      error_message = "No such top-level OU: ${join(", ", local.unknown_ous)}"
    }
  }
}

# A group can arrive later than its account, so it must not hold up the others.
check "groups_exist" {
  assert {
    condition     = length(local.missing_groups) == 0
    error_message = "No access yet for groups that Identity Center doesn't have: ${join(", ", local.missing_groups)}"
  }
}

resource "aws_ssoadmin_account_assignment" "this" {
  for_each           = { for key, grant in local.grants : key => grant if contains(keys(local.group_ids), grant.group) }
  instance_arn       = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  permission_set_arn = var.permission_set_arns[each.value.set]
  principal_type     = "GROUP"
  principal_id       = local.group_ids[each.value.group]
  target_type        = "AWS_ACCOUNT"
  target_id          = local.accounts[each.value.account]

  depends_on = [terraform_data.valid]
}
