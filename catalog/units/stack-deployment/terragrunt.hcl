include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../..//modules/stack-deployment"

  update_source_with_cas = true
}

# The buckets have to exist before anything is uploaded.
dependencies {
  paths = ["../../artifacts"]
}

inputs = merge(values.config, {
  name = values.name

  # Built here, because a full path in the values would differ between checkouts.
  functions_dir = "${get_repo_root()}/${values.functions_dir}"
})
