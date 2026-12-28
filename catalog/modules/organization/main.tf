data "aws_organizations_organization" "this" {}

locals {
  root_id = data.aws_organizations_organization.this.roots[0].id

  # An account that is being closed waits in a shared OU that always exists, so
  # the OU it leaves can be removed straight away. AWS keeps a closed account
  # there for 90 days.
  account_ou = { for name, a in var.accounts : name => a.status == "closing" ? var.suspended_ou : a.ou }

  # All OU paths, parents included: "workloads/prod/payments" gives three.
  # Accounts that name the same path share the OU.
  ou_paths = toset(flatten([
    for path in concat(values(local.account_ou), [var.suspended_ou]) : [
      for depth in range(1, length(split("/", path)) + 1) :
      join("/", slice(split("/", path), 0, depth))
    ]
  ]))

  by_depth = {
    for depth in range(1, 6) :
    depth => toset([for p in local.ou_paths : p if length(split("/", p)) == depth])
  }

  ou_ids = merge(
    { for p, ou in aws_organizations_organizational_unit.level_1 : p => ou.id },
    { for p, ou in aws_organizations_organizational_unit.level_2 : p => ou.id },
    { for p, ou in aws_organizations_organizational_unit.level_3 : p => ou.id },
    { for p, ou in aws_organizations_organizational_unit.level_4 : p => ou.id },
    { for p, ou in aws_organizations_organizational_unit.level_5 : p => ou.id },
  )
}

resource "aws_organizations_organizational_unit" "level_1" {
  for_each  = local.by_depth[1]
  name      = basename(each.key)
  parent_id = local.root_id

  lifecycle { create_before_destroy = true }
}

resource "aws_organizations_organizational_unit" "level_2" {
  for_each  = local.by_depth[2]
  name      = basename(each.key)
  parent_id = aws_organizations_organizational_unit.level_1[dirname(each.key)].id

  lifecycle { create_before_destroy = true }
}

resource "aws_organizations_organizational_unit" "level_3" {
  for_each  = local.by_depth[3]
  name      = basename(each.key)
  parent_id = aws_organizations_organizational_unit.level_2[dirname(each.key)].id

  lifecycle { create_before_destroy = true }
}

resource "aws_organizations_organizational_unit" "level_4" {
  for_each  = local.by_depth[4]
  name      = basename(each.key)
  parent_id = aws_organizations_organizational_unit.level_3[dirname(each.key)].id

  lifecycle { create_before_destroy = true }
}

resource "aws_organizations_organizational_unit" "level_5" {
  for_each  = local.by_depth[5]
  name      = basename(each.key)
  parent_id = aws_organizations_organizational_unit.level_4[dirname(each.key)].id

  lifecycle { create_before_destroy = true }
}

resource "aws_organizations_account" "this" {
  for_each  = var.accounts
  name      = each.key
  email     = each.value.email
  parent_id = local.ou_ids[local.account_ou[each.key]]

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [role_name, iam_user_access_to_billing]

    postcondition {
      condition     = each.value.id == null || self.id == each.value.id
      error_message = "${each.key}: the ID in account.yaml is not the ID of this account."
    }
  }
}
