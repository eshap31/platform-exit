mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::000000000009:role/x" }
  }
  mock_resource "aws_kinesis_firehose_delivery_stream" {
    defaults = { arn = "arn:aws:firehose:eu-west-1:000000000009:deliverystream/central-logs" }
  }
  mock_resource "aws_cloudwatch_log_destination" {
    defaults = { arn = "arn:aws:logs:eu-west-1:000000000009:destination:central-logs" }
  }
}

run "one_destination_per_region" {
  command = apply
  variables {
    organization_id = "o-abcdef1234"
    regions         = ["eu-west-1", "us-east-1"]
    bucket_name     = "central-logs"
    kms_key_arn     = "arn:aws:kms:eu-west-1:000000000009:key/x"
  }
  assert {
    condition     = length(aws_cloudwatch_log_destination.this) == 2 && length(aws_cloudwatch_log_destination_policy.this) == 2
    error_message = "expected a destination and policy per region"
  }
}
