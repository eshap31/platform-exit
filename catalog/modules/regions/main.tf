data "aws_caller_identity" "this" {}

# Regions that are on in every account without opting in.
data "aws_regions" "default" {
  all_regions = true

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

resource "aws_account_region" "this" {
  for_each    = var.opt_in_regions
  region_name = each.key
  enabled     = true
}

# Terraform can adopt a default VPC but not delete one it never managed, so a
# script does it, once per region. It stops if anything still uses the VPC.
resource "terraform_data" "default_vpc_removed" {
  for_each = var.delete_default_vpcs ? setunion(data.aws_regions.default.names, var.opt_in_regions) : []

  triggers_replace = [data.aws_caller_identity.this.account_id, each.key]

  provisioner "local-exec" {
    command = "python3 ${path.module}/delete_default_vpc.py"
    environment = {
      VPC_REGION   = each.key
      VPC_ROLE_ARN = var.role_arn
    }
  }

  depends_on = [aws_account_region.this]
}
