include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../..//modules/account-access"

  update_source_with_cas = true
}

dependency "permission_sets" {
  config_path = values.permission_sets_path

  # A set added in the same pull request has no ARN until it is applied. Until
  # then the plan shows a placeholder for it. Sets that exist use their real ARN.
  mock_outputs = {
    arns = {
      for set in concat(keys(values.access), keys(values.user_access)) :
      set => "arn:aws:sso:::permissionSet/ssoins-0000000000000000/ps-0000000000000000"
    }
  }
  mock_outputs_merge_strategy_with_state  = "deep_map_only"
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  account_id          = values.account_id
  access              = values.access
  user_access         = values.user_access
  permission_set_arns = dependency.permission_sets.outputs.arns
}
