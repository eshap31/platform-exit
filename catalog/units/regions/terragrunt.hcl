include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../..//modules/regions"

  update_source_with_cas = true
}

# opt_in_regions and delete_default_vpcs.
inputs = merge(values.config, {
  # The role the provider uses when it applies, for the deletion script.
  role_arn = "arn:aws:iam::${values.account_id}:role/platform-apply"
})
