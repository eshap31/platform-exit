data "aws_organizations_organization" "this" {
  return_organization_only = true
}

resource "aws_s3_bucket" "this" {
  for_each = var.regions
  region   = each.value
  bucket   = "${var.bucket_prefix}-${each.value}"
}

# The roles that StackSets uses in each account read templates' Lambda code here.
resource "aws_s3_bucket_policy" "this" {
  for_each = var.regions
  region   = each.value
  bucket   = aws_s3_bucket.this[each.value].bucket

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "StackSetRolesRead"
      Effect    = "Allow"
      Action    = "s3:GetObject"
      Principal = { AWS = "*" }
      Resource  = "${aws_s3_bucket.this[each.value].arn}/*"
      Condition = {
        StringEquals = { "aws:PrincipalOrgID" = data.aws_organizations_organization.this.id }
        ArnLike      = { "aws:PrincipalArn" = "arn:aws:iam::*:role/stacksets-exec-*" }
      }
    }]
  })
}
