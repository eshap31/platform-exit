# One policy per region sends every log group, existing and new, to the log
# archive account. The filter skips groups that would send logs in a circle.
resource "aws_cloudwatch_log_account_policy" "forward" {
  for_each    = var.regions
  region      = each.key
  policy_name = "forward-to-log-archive"
  policy_type = "SUBSCRIPTION_FILTER_POLICY"

  policy_document = jsonencode({
    DestinationArn = "arn:aws:logs:${each.key}:${var.log_archive_account_id}:destination:central-logs"
    FilterPattern  = ""
    Distribution   = "Random"
  })

  selection_criteria = length(var.excluded_log_groups) == 0 ? null : "LogGroupName NOT IN ${jsonencode(var.excluded_log_groups)}"
}
