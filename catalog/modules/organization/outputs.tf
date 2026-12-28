output "account_ids" {
  description = "Account ID by account name."
  value       = { for name, a in aws_organizations_account.this : name => a.id }
}
