include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../..//modules/organization"

  update_source_with_cas = true
}

inputs = {
  accounts = values.accounts
}
