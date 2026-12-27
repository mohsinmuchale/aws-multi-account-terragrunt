output "vault_arn" {
  value = aws_backup_vault.this.arn
}
output "iam_role_arn" {
  value = var.create_iam_role ? aws_iam_role.backup_role[0].arn : null
}
