data "aws_ssoadmin_instances" "this" {}

locals {
  grants = merge([
    for set, groups in var.access : {
      for group in groups : "${set}/${group}" => { set = set, group = group }
    }
  ]...)
}

data "aws_identitystore_group" "this" {
  for_each          = toset(flatten([for groups in values(var.access) : tolist(groups)]))
  identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]

  alternate_identifier {
    unique_attribute {
      attribute_path  = "DisplayName"
      attribute_value = each.key
    }
  }
}

resource "aws_ssoadmin_account_assignment" "this" {
  for_each           = local.grants
  instance_arn       = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  permission_set_arn = var.permission_set_arns[each.value.set]
  principal_type     = "GROUP"
  principal_id       = data.aws_identitystore_group.this[each.value.group].group_id
  target_type        = "AWS_ACCOUNT"
  target_id          = var.account_id
}

locals {
  user_grants = merge([
    for set, users in var.user_access : {
      for user in users : "${set}/${user}" => { set = set, user = user }
    }
  ]...)
}

data "aws_identitystore_user" "this" {
  for_each          = toset(flatten([for users in values(var.user_access) : tolist(users)]))
  identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]

  alternate_identifier {
    unique_attribute {
      attribute_path  = "UserName"
      attribute_value = each.key
    }
  }
}

resource "aws_ssoadmin_account_assignment" "user" {
  for_each           = local.user_grants
  instance_arn       = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  permission_set_arn = var.permission_set_arns[each.value.set]
  principal_type     = "USER"
  principal_id       = data.aws_identitystore_user.this[each.value.user].user_id
  target_type        = "AWS_ACCOUNT"
  target_id          = var.account_id
}
