output "arns" {
  description = "Permission set ARN by name."
  value       = { for name, ps in aws_ssoadmin_permission_set.this : name => ps.arn }
}
