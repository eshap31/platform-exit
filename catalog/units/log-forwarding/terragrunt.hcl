include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../..//modules/log-forwarding"

  update_source_with_cas = true
}

# An opt-in region has to be on before a policy can be created there. The unit
# is not generated in an account that turns it off.
dependencies {
  paths = values.wait_for_regions ? ["../regions"] : []
}

# regions and excluded_log_groups.
inputs = merge(values.config, {
  log_archive_account_id = values.log_archive_account_id
})
