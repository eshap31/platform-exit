resource "aws_iam_account_alias" "this" {
  account_alias = var.account_alias
}

resource "aws_budgets_budget" "monthly" {
  name         = "monthly"
  budget_type  = "COST"
  time_unit    = "MONTHLY"
  limit_amount = var.budget_usd
  limit_unit   = "USD"

  dynamic "notification" {
    for_each = toset(["ACTUAL", "FORECASTED"])

    content {
      notification_type          = notification.value
      comparison_operator        = "GREATER_THAN"
      threshold                  = var.budget_alert_percent
      threshold_type             = "PERCENTAGE"
      subscriber_email_addresses = var.budget_alert_emails
    }
  }
}

# Every file in policies/ becomes an IAM policy with the file's name. Permission
# sets refer to these by name, so they have to exist in every account.
resource "aws_iam_policy" "shared" {
  for_each = fileset("${path.module}/policies", "*.json")
  name     = trimsuffix(each.key, ".json")
  policy   = file("${path.module}/policies/${each.key}")
}
