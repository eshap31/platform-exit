include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../..//modules/developer-access"

  update_source_with_cas = true
}

dependency "permission_sets" {
  config_path = values.permission_sets_path

  # A set added in the same pull request has no ARN until it is applied. Until
  # then the plan shows a placeholder for it. Sets that exist use their real ARN.
  mock_outputs = {
    arns = {
      for set in values.permission_set_names :
      set => "arn:aws:sso:::permissionSet/ssoins-0000000000000000/ps-0000000000000000"
    }
  }
  mock_outputs_merge_strategy_with_state  = "deep_map_only"
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  default             = values.access.default
  exceptions          = try(values.access.exceptions, {})
  permission_set_arns = dependency.permission_sets.outputs.arns
}
