# An account whose ID is already known is imported. Once it is in the state the
# block does nothing, so accounts created here pass through it unharmed.
import {
  for_each = { for name, a in var.accounts : name => a.id if a.id != null }
  to       = aws_organizations_account.this[each.key]
  id       = each.value
}

# OUs are looked up in AWS by path, one level at a time. One that already
# exists is imported, and the rest are created.
locals {
  # Parents whose children have to be listed, by depth.
  parents = {
    for depth in range(1, 5) :
    depth => toset([for path in local.by_depth[depth + 1] : dirname(path)])
  }

  existing_1 = { for ou in data.aws_organizations_organizational_units.root.children : ou.name => ou.id }
  existing_2 = merge([
    for parent, units in data.aws_organizations_organizational_units.level_1 :
    { for ou in units.children : "${parent}/${ou.name}" => ou.id }
  ]...)
  existing_3 = merge([
    for parent, units in data.aws_organizations_organizational_units.level_2 :
    { for ou in units.children : "${parent}/${ou.name}" => ou.id }
  ]...)
  existing_4 = merge([
    for parent, units in data.aws_organizations_organizational_units.level_3 :
    { for ou in units.children : "${parent}/${ou.name}" => ou.id }
  ]...)
  existing_5 = merge([
    for parent, units in data.aws_organizations_organizational_units.level_4 :
    { for ou in units.children : "${parent}/${ou.name}" => ou.id }
  ]...)
}

data "aws_organizations_organizational_units" "root" {
  parent_id = local.root_id
}

data "aws_organizations_organizational_units" "level_1" {
  for_each  = { for path, id in local.existing_1 : path => id if contains(local.parents[1], path) }
  parent_id = each.value
}

data "aws_organizations_organizational_units" "level_2" {
  for_each  = { for path, id in local.existing_2 : path => id if contains(local.parents[2], path) }
  parent_id = each.value
}

data "aws_organizations_organizational_units" "level_3" {
  for_each  = { for path, id in local.existing_3 : path => id if contains(local.parents[3], path) }
  parent_id = each.value
}

data "aws_organizations_organizational_units" "level_4" {
  for_each  = { for path, id in local.existing_4 : path => id if contains(local.parents[4], path) }
  parent_id = each.value
}

import {
  for_each = { for path, id in local.existing_1 : path => id if contains(local.by_depth[1], path) }
  to       = aws_organizations_organizational_unit.level_1[each.key]
  id       = each.value
}

import {
  for_each = { for path, id in local.existing_2 : path => id if contains(local.by_depth[2], path) }
  to       = aws_organizations_organizational_unit.level_2[each.key]
  id       = each.value
}

import {
  for_each = { for path, id in local.existing_3 : path => id if contains(local.by_depth[3], path) }
  to       = aws_organizations_organizational_unit.level_3[each.key]
  id       = each.value
}

import {
  for_each = { for path, id in local.existing_4 : path => id if contains(local.by_depth[4], path) }
  to       = aws_organizations_organizational_unit.level_4[each.key]
  id       = each.value
}

import {
  for_each = { for path, id in local.existing_5 : path => id if contains(local.by_depth[5], path) }
  to       = aws_organizations_organizational_unit.level_5[each.key]
  id       = each.value
}
