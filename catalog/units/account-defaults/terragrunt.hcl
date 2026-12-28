include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../..//modules/account-defaults"

  update_source_with_cas = true
}

# account_alias and the budget_* settings.
inputs = values.config
