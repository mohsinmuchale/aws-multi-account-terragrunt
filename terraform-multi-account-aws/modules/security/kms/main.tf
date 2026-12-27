resource "aws_kms_key" "this" {
  for_each                = var.kms_keys
  description             = each.value.description
  deletion_window_in_days = 30
  enable_key_rotation     = true
  multi_region            = each.value.multi_region
  policy                  = each.value.policy_json
  tags                    = var.tags

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_kms_alias" "this" {
  for_each      = var.kms_keys
  name          = "alias/${each.key}"
  target_key_id = aws_kms_key.this[each.key].key_id
}

