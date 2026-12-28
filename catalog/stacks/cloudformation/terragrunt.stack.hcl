# One StackSet per folder in the folder that the live repository passes.
locals {
  root = "${get_repo_root()}/${values.folder}"

  deployments = {
    for path in mark_glob_as_read("${local.root}/*/deployment.yaml") :
    basename(dirname(path)) => yamldecode(file(path))
  }

  # Source files of each Lambda function: functions/<Name>/...
  sources = {
    for name in keys(local.deployments) : name => {
      for path in fileset("${local.root}/${name}/functions", "*/**") :
      split("/", path)[0] => path...
    }
  }
}

unit "artifacts" {
  source = "../..//units/cloudformation-artifacts"
  path   = "artifacts"

  update_source_with_cas = true

  values = {
    # The home region holds the templates.
    regions       = distinct(concat([values.home_region], flatten([for d in local.deployments : d.regions])))
    bucket_prefix = values.artifact_bucket_prefix
  }
}

unit "deployment" {
  expansion {
    for_each = local.deployments
  }

  source = "../..//units/stack-deployment"
  path   = "deployments/${each.key}"

  update_source_with_cas = true

  values = {
    name          = each.key
    functions_dir = "${values.folder}/${each.key}/functions"

    # The template and a hash of the code are part of the values, so a change to
    # either one selects this unit.
    config = merge(each.value, {
      artifact_bucket_prefix = values.artifact_bucket_prefix
      template               = file("${local.root}/${each.key}/template.yaml")
      functions = {
        for name, paths in local.sources[each.key] : name => substr(sha256(join("\n", [
          for path in sort(paths) : "${path} ${filesha256("${local.root}/${each.key}/functions/${path}")}"
        ])), 0, 16)
      }
    })
  }
}
