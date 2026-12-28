locals {
  # Stop on a permission set that has no file.
  undefined = setsubtract(
    concat(
      values.access.default.permission_sets,
      flatten([for e in values(try(values.access.exceptions, {})) : try(e.permission_sets, [])]),
    ),
    keys(values.permission_sets),
  )
  check = length(local.undefined) == 0 ? true : tobool("Permission sets without a file: ${join(", ", local.undefined)}")
}

unit "permission-sets" {
  source = "../..//units/permission-sets"
  path   = "permission-sets"

  update_source_with_cas = true

  values = {
    permission_sets = values.permission_sets
    owner           = values.owner
  }
}

unit "access" {
  source = "../..//units/developer-access"
  path   = "access"

  update_source_with_cas = true

  values = {
    permission_sets_path = "../permission-sets"
    permission_set_names = keys(values.permission_sets)
    access               = values.access
  }
}
