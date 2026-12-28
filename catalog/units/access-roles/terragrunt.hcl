include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../..//modules/access-roles"

  update_source_with_cas = true
}

inputs = {
  pipeline_account_id = values.pipeline_account_id
}
