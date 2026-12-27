resource "aws_backup_vault" "this" {
  name        = var.vault_name
  kms_key_arn = var.vault_kms_key_arn
  tags        = var.tags
}

resource "aws_backup_vault_policy" "this" {
  count             = var.vault_policy != null ? 1 : 0
  backup_vault_name = aws_backup_vault.this.name
  policy            = var.vault_policy
}

#resource "aws_backup_vault_lock_configuration" "test" {
#  # Only create the lock if the variable is set to true
#  count = var.enable_vault_lock ? 1 : 0

#  backup_vault_name   = aws_backup_vault.this.name
#  changeable_for_days = var.vault_lock_configuration.changeable_for_days
#  min_retention_days  = var.vault_lock_configuration.min_retention_days
#  max_retention_days  = var.vault_lock_configuration.max_retention_days
#}

# Attach S3 Backup Policy
resource "aws_iam_role_policy_attachment" "s3_backup" {
  count      = var.create_iam_role ? 1 : 0
  role       = aws_iam_role.backup_role[0].name
  policy_arn = "arn:aws:iam::aws:policy/AWSBackupServiceRolePolicyForS3Backup"
}

# Attach S3 Restore Policy
resource "aws_iam_role_policy_attachment" "s3_restore" {
  count      = var.create_iam_role ? 1 : 0
  role       = aws_iam_role.backup_role[0].name
  policy_arn = "arn:aws:iam::aws:policy/AWSBackupServiceRolePolicyForS3Restore"
}

resource "aws_backup_plan" "this" {
  count = var.plan_name != "" ? 1 : 0
  name  = var.plan_name

  dynamic "rule" {
    for_each = var.rules
    content {
      rule_name         = rule.value.name
      target_vault_name = aws_backup_vault.this.name
      schedule          = lookup(rule.value, "schedule", null)
#      copy_tags         = lookup(rule.value, "copy_tags", true)

      dynamic "lifecycle" {
        for_each = length(lookup(rule.value, "lifecycle", {})) > 0 ? [rule.value.lifecycle] : []
        content {
          cold_storage_after = lookup(lifecycle.value, "cold_storage_after", null)
          delete_after       = lookup(lifecycle.value, "delete_after", null)
        }
      }

      dynamic "copy_action" {
        for_each = lookup(rule.value, "copy_action", [])
        content {
          destination_vault_arn = copy_action.value.destination_vault_arn

          dynamic "lifecycle" {
            for_each = length(lookup(copy_action.value, "lifecycle", {})) > 0 ? [copy_action.value.lifecycle] : []
            content {
              cold_storage_after = lookup(lifecycle.value, "cold_storage_after", null)
              delete_after       = lookup(lifecycle.value, "delete_after", null)
            }
          }
        }
      }
    }
  }
  tags = var.tags
}

resource "aws_backup_selection" "this" {
  for_each     = var.plan_name != "" ? { for sel in var.selections : sel.name => sel } : {}
  name         = each.value.name
  iam_role_arn = var.create_iam_role ? aws_iam_role.backup_role[0].arn : "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.iam_role_name}"
  plan_id      = aws_backup_plan.this[0].id

  dynamic "selection_tag" {
    for_each = lookup(each.value, "selection_tags", [])
    content {
      type  = selection_tag.value.type
      key   = selection_tag.value.key
      value = selection_tag.value.value
    }
  }
}

data "aws_caller_identity" "current" {}
