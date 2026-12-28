include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../..//modules/cloudformation-artifacts"

  update_source_with_cas = true
}

inputs = {
  regions       = values.regions
  bucket_prefix = values.bucket_prefix
}
