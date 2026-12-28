mock_provider "aws" {}

run "one_bucket_per_region" {
  variables {
    regions       = ["eu-west-1", "us-east-1"]
    bucket_prefix = "example-cloudformation"
  }
  assert {
    condition     = toset([for b in aws_s3_bucket.this : b.bucket]) == toset(["example-cloudformation-eu-west-1", "example-cloudformation-us-east-1"])
    error_message = "every region needs its own bucket"
  }
}
