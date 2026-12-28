mock_provider "aws" {}

variables {
  account_alias        = "example-payments-prod"
  budget_usd           = 100
  budget_alert_percent = 80
  budget_alert_emails  = ["cloud-costs@example.com"]
}

run "alias_budget_and_policies" {
  command = plan
  assert {
    condition     = aws_iam_account_alias.this.account_alias == "example-payments-prod"
    error_message = "unexpected alias"
  }
  assert {
    condition     = toset([for n in aws_budgets_budget.monthly.notification : n.notification_type]) == toset(["ACTUAL", "FORECASTED"])
    error_message = "expected an alert for actual and for forecasted cost"
  }
  assert {
    condition     = contains([for p in aws_iam_policy.shared : p.name], "SupportCases")
    error_message = "each file in policies/ becomes a policy"
  }
}

run "alias_must_be_valid" {
  command = plan
  variables {
    account_alias = "Payments_Prod"
  }
  expect_failures = [var.account_alias]
}

run "alerts_need_someone" {
  command = plan
  variables {
    budget_alert_emails = []
  }
  expect_failures = [var.budget_alert_emails]
}
