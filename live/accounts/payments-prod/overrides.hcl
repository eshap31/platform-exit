# Where this account differs from the catalog's defaults: stack, unit, inputs.
locals {
  account = yamldecode(file("account.yaml"))

  overrides = {
    baseline = {
      account-defaults = {
        inputs = {
          budget_usd = local.account.ring == "prod" ? 500 : 50
        }
      }
    }
  }
}
