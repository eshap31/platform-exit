data "aws_organizations_organization" "this" {}

data "aws_region" "current" {}

# AWS Organizations deploys this to every account, also ones that join later.
# It never reaches the management account, where roles.yaml is deployed by hand.
resource "aws_cloudformation_stack_set" "this" {
  name             = "platform-access-roles"
  description      = "Roles that the platform pipeline uses in every account"
  permission_model = "SERVICE_MANAGED"
  template_body    = file("${path.module}/roles.yaml")
  parameters       = { PipelineAccountId = var.pipeline_account_id }
  capabilities     = ["CAPABILITY_NAMED_IAM"]

  # An account that leaves the organization keeps its roles until someone
  # removes them, so a mistake can't lock the pipeline out.
  auto_deployment {
    enabled                          = true
    retain_stacks_on_account_removal = true
  }

  managed_execution {
    active = true
  }

  operation_preferences {
    failure_tolerance_percentage = 10
    max_concurrent_percentage    = 25
  }
}

# IAM is global, so one region is enough.
resource "aws_cloudformation_stack_instances" "this" {
  stack_set_name = aws_cloudformation_stack_set.this.name
  regions        = [data.aws_region.current.region]
  retain_stacks  = true

  deployment_targets {
    organizational_unit_ids = [data.aws_organizations_organization.this.roots[0].id]
  }

  operation_preferences {
    failure_tolerance_percentage = 10
    max_concurrent_percentage    = 25
  }
}
