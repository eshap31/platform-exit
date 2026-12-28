include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../..//modules/permission-sets"

  update_source_with_cas = true
}

inputs = {
  permission_sets = values.permission_sets
  owner           = values.owner
}
