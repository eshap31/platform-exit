data "aws_ssoadmin_instances" "this" {}

locals {
  instance_arn = tolist(data.aws_ssoadmin_instances.this.arns)[0]

  managed = merge([
    for name, ps in var.permission_sets : {
      for policy in ps.managed_policies : "${name}/${policy}" => { set = name, policy = policy }
    }
  ]...)

  customer_managed = merge([
    for name, ps in var.permission_sets : {
      for policy in ps.customer_managed_policies : "${name}/${policy}" => { set = name, policy = policy }
    }
  ]...)
}

resource "aws_ssoadmin_permission_set" "this" {
  for_each         = var.permission_sets
  instance_arn     = local.instance_arn
  name             = each.key
  description      = each.value.description
  session_duration = each.value.session_duration
  tags             = { owner = var.owner }
}

resource "aws_ssoadmin_managed_policy_attachment" "this" {
  for_each           = local.managed
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.set].arn
  managed_policy_arn = "arn:aws:iam::aws:policy/${each.value.policy}"
}

resource "aws_ssoadmin_customer_managed_policy_attachment" "this" {
  for_each           = local.customer_managed
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.set].arn

  customer_managed_policy_reference {
    name = each.value.policy
  }
}

resource "aws_ssoadmin_permission_set_inline_policy" "this" {
  for_each           = { for name, ps in var.permission_sets : name => ps.inline_policy if ps.inline_policy != null }
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.key].arn
  inline_policy      = each.value
}
