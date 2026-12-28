# Turns OU paths into OU IDs.
data "aws_organizations_organization" "this" {}

data "aws_organizations_organizational_units" "root" {
  parent_id = data.aws_organizations_organization.this.roots[0].id
}

data "aws_organizations_organizational_units" "level_1" {
  for_each  = { for path, id in local.ous_1 : path => id if contains(local.parents, path) }
  parent_id = each.value
}

data "aws_organizations_organizational_units" "level_2" {
  for_each  = { for path, id in local.ous_2 : path => id if contains(local.parents, path) }
  parent_id = each.value
}

data "aws_organizations_organizational_units" "level_3" {
  for_each  = { for path, id in local.ous_3 : path => id if contains(local.parents, path) }
  parent_id = each.value
}

data "aws_organizations_organizational_units" "level_4" {
  for_each  = { for path, id in local.ous_4 : path => id if contains(local.parents, path) }
  parent_id = each.value
}

locals {
  # Every OU on the way to a target, so that only those are listed.
  parents = toset(flatten([
    for path in var.ous : [
      for depth in range(1, length(split("/", path))) :
      join("/", slice(split("/", path), 0, depth))
    ]
  ]))

  ous_1 = { for ou in data.aws_organizations_organizational_units.root.children : ou.name => ou.id }
  ous_2 = merge([
    for parent, units in data.aws_organizations_organizational_units.level_1 :
    { for ou in units.children : "${parent}/${ou.name}" => ou.id }
  ]...)
  ous_3 = merge([
    for parent, units in data.aws_organizations_organizational_units.level_2 :
    { for ou in units.children : "${parent}/${ou.name}" => ou.id }
  ]...)
  ous_4 = merge([
    for parent, units in data.aws_organizations_organizational_units.level_3 :
    { for ou in units.children : "${parent}/${ou.name}" => ou.id }
  ]...)
  ous_5 = merge([
    for parent, units in data.aws_organizations_organizational_units.level_4 :
    { for ou in units.children : "${parent}/${ou.name}" => ou.id }
  ]...)
  ous = merge(local.ous_1, local.ous_2, local.ous_3, local.ous_4, local.ous_5)

  unknown = [for path in var.ous : path if !contains(keys(local.ous), path)]
}
