# ---------------------------------------------------------------------------
# 1. ECR Repository
# ---------------------------------------------------------------------------
resource "aws_ecr_repository" "this" {
  name                 = var.repository_name
  image_tag_mutability = var.image_tag_mutability
  force_delete         = var.force_delete

  # Mutable tag exclusions are only meaningful when the repo is IMMUTABLE.
  # The provider expects this nested block only when exclusions are supplied.
  dynamic "image_tag_mutability_exclusion_filter" {
    for_each = var.image_tag_mutability == "IMMUTABLE" ? var.mutable_tag_exclusions : []
    content {
      filter      = image_tag_mutability_exclusion_filter.value
      filter_type = "WILDCARD"
    }
  }

  image_scanning_configuration {
    scan_on_push = var.scan_on_push
  }

  encryption_configuration {
    encryption_type = "KMS"
    kms_key         = var.kms_key_arn
  }

  tags = {
    Name        = var.repository_name
    Environment = var.environment
  }
}

# ---------------------------------------------------------------------------
# 2. Lifecycle Policy (count-based and/or day-based, built dynamically)
# ---------------------------------------------------------------------------
locals {
  # Build Rule 1 as a standalone JSON string (so Terraform can't coerce its types)
  rule_count_json = var.enable_lifecycle_policy_by_count ? (
    var.lifecycle_policy_tag_status == "tagged" ? jsonencode({
      rulePriority = 1
      description  = "Expire all but the most recent ${var.lifecycle_policy_image_count} images"
      selection = {
        tagStatus     = var.lifecycle_policy_tag_status
        tagPrefixList = var.lifecycle_policy_tag_prefixes
        countType     = "imageCountMoreThan"
        countNumber   = tonumber(var.lifecycle_policy_image_count)
      }
      action = { type = "expire" }
    }) : jsonencode({
      rulePriority = 1
      description  = "Expire all but the most recent ${var.lifecycle_policy_image_count} images"
      selection = {
        tagStatus   = var.lifecycle_policy_tag_status
        countType   = "imageCountMoreThan"
        countNumber = tonumber(var.lifecycle_policy_image_count)
      }
      action = { type = "expire" }
    })
  ) : ""

  # Build Rule 2 as a standalone JSON string
  rule_days_json = var.enable_lifecycle_policy_by_days ? (
    var.lifecycle_policy_tag_status == "tagged" ? jsonencode({
      rulePriority = var.enable_lifecycle_policy_by_count ? 2 : 1
      description  = "Expire images older than ${var.lifecycle_policy_expire_days} days"
      selection = {
        tagStatus     = var.lifecycle_policy_tag_status
        tagPrefixList = var.lifecycle_policy_tag_prefixes
        countType     = "sinceImagePushed"
        countUnit     = "days"
        countNumber   = tonumber(var.lifecycle_policy_expire_days)
      }
      action = { type = "expire" }
    }) : jsonencode({
      rulePriority = var.enable_lifecycle_policy_by_count ? 2 : 1
      description  = "Expire images older than ${var.lifecycle_policy_expire_days} days"
      selection = {
        tagStatus   = var.lifecycle_policy_tag_status
        countType   = "sinceImagePushed"
        countUnit   = "days"
        countNumber = tonumber(var.lifecycle_policy_expire_days)
      }
      action = { type = "expire" }
    })
  ) : ""

  # Combine the JSON strings manually to bypass Terraform's aggressive map typing
  valid_rule_jsons  = compact([local.rule_count_json, local.rule_days_json])
  final_policy_json = "{ \"rules\": [ ${join(",", local.valid_rule_jsons)} ] }"

  lifecycle_policy_enabled = length(local.valid_rule_jsons) > 0
}

resource "aws_ecr_lifecycle_policy" "this" {
  count      = length(local.valid_rule_jsons) > 0 ? 1 : 0
  repository = aws_ecr_repository.this.name
  policy     = local.final_policy_json
}
