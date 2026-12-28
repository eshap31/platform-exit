mock_provider "aws" {}

run "one_policy_per_region" {
  command = plan
  variables {
    regions                = ["eu-west-1", "us-east-1"]
    log_archive_account_id = "000000000009"
    excluded_log_groups    = ["/noisy"]
  }
  assert {
    condition     = jsondecode(aws_cloudwatch_log_account_policy.forward["us-east-1"].policy_document).DestinationArn == "arn:aws:logs:us-east-1:000000000009:destination:central-logs"
    error_message = "the destination must be in the same region as the log group"
  }
  assert {
    condition     = aws_cloudwatch_log_account_policy.forward["us-east-1"].selection_criteria == "LogGroupName NOT IN [\"/noisy\"]"
    error_message = "unexpected selection"
  }
}
