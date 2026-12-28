data "aws_iam_policy_document" "firehose_trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["firehose.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "firehose" {
  statement {
    actions   = ["s3:PutObject", "s3:AbortMultipartUpload", "s3:GetBucketLocation", "s3:ListBucket", "s3:ListBucketMultipartUploads"]
    resources = ["arn:aws:s3:::${var.bucket_name}", "arn:aws:s3:::${var.bucket_name}/*"]
  }
  statement {
    actions   = ["kms:GenerateDataKey", "kms:Decrypt"]
    resources = [var.kms_key_arn]
  }
}

resource "aws_iam_role" "firehose" {
  name               = "central-logs-firehose"
  assume_role_policy = data.aws_iam_policy_document.firehose_trust.json
}

resource "aws_iam_role_policy" "firehose" {
  role   = aws_iam_role.firehose.id
  policy = data.aws_iam_policy_document.firehose.json
}

# One stream in the home region receives the logs of every region.
resource "aws_kinesis_firehose_delivery_stream" "logs" {
  name        = "central-logs"
  destination = "extended_s3"

  extended_s3_configuration {
    role_arn            = aws_iam_role.firehose.arn
    bucket_arn          = "arn:aws:s3:::${var.bucket_name}"
    kms_key_arn         = var.kms_key_arn
    prefix              = "cloudwatch-logs/!{timestamp:yyyy/MM/dd/HH}/"
    error_output_prefix = "cloudwatch-logs-errors/!{firehose:error-output-type}/!{timestamp:yyyy/MM/dd}/"
    # CloudWatch Logs already compresses what it sends.
    compression_format = "UNCOMPRESSED"
  }
}

data "aws_iam_policy_document" "logs_trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["logs.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceOrgID"
      values   = [var.organization_id]
    }
  }
}

resource "aws_iam_role" "logs" {
  name               = "central-logs-destination"
  assume_role_policy = data.aws_iam_policy_document.logs_trust.json
}

resource "aws_iam_role_policy" "logs" {
  role = aws_iam_role.logs.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["firehose:PutRecord", "firehose:PutRecordBatch"]
      Resource = aws_kinesis_firehose_delivery_stream.logs.arn
    }]
  })
}

# Log groups can only send to a destination in their own region.
resource "aws_cloudwatch_log_destination" "this" {
  for_each   = var.regions
  region     = each.key
  name       = "central-logs"
  role_arn   = aws_iam_role.logs.arn
  target_arn = aws_kinesis_firehose_delivery_stream.logs.arn

  depends_on = [aws_iam_role_policy.logs]
}

resource "aws_cloudwatch_log_destination_policy" "this" {
  for_each         = var.regions
  region           = each.key
  destination_name = aws_cloudwatch_log_destination.this[each.key].name

  access_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = "*"
      Action    = ["logs:PutSubscriptionFilter", "logs:PutAccountPolicy"]
      Resource  = aws_cloudwatch_log_destination.this[each.key].arn
      Condition = { StringEquals = { "aws:PrincipalOrgID" = var.organization_id } }
    }]
  })
}
