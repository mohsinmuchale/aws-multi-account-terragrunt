locals {
  resolved_buckets = {
    for k, v in var.buckets : k => {
      bucket_name               = v.bucket_name
      enable_versioning         = v.enable_versioning
      enable_lifecycle          = v.enable_lifecycle
      lifecycle_expiration_days = v.lifecycle_expiration_days
      bucket_policy             = v.bucket_policy
      tags                      = v.tags
      
      # Resolution Logic: v.enable_cors (YAML) vs var.enable_cors (Terragrunt top-level)
      enable_kms_encryption     = v.enable_kms_encryption != null ? v.enable_kms_encryption : var.enable_kms_encryption
      enable_cors               = v.enable_cors != null ? v.enable_cors : var.enable_cors
      enable_object_lock        = v.enable_object_lock != null ? v.enable_object_lock : var.enable_object_lock
      object_lock_days          = v.object_lock_days != null ? v.object_lock_days : var.object_lock_days
    }
  }
}

resource "aws_s3_bucket" "this" {
  for_each = local.resolved_buckets
  bucket   = each.value.bucket_name

  object_lock_enabled = each.value.enable_object_lock
  force_destroy       = var.environment == "tfs-sandbox-sre" ? true : false

  tags = merge(
    {
      Name         = each.value.bucket_name
      Environment  = var.environment
      "Managed By" = "Terragrunt"
    },
    each.value.tags
  )
}

resource "aws_s3_bucket_public_access_block" "this" {
  for_each = aws_s3_bucket.this
  bucket   = each.value.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "this" {
  for_each = { for k, v in local.resolved_buckets : k => v if v.enable_versioning || v.enable_object_lock }
  bucket   = aws_s3_bucket.this[each.key].id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = { for k, v in local.resolved_buckets : k => v if v.enable_kms_encryption }
  bucket   = aws_s3_bucket.this[each.key].id
  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = var.kms_key_arn
      sse_algorithm     = "aws:kms"
    }
    bucket_key_enabled = true 
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  for_each = { for k, v in local.resolved_buckets : k => v if v.enable_lifecycle }
  bucket   = aws_s3_bucket.this[each.key].id
  rule {
    id     = "expire-old-versions"
    status = "Enabled"
    noncurrent_version_expiration { noncurrent_days = each.value.lifecycle_expiration_days }
    abort_incomplete_multipart_upload { days_after_initiation = 7 }
  }
}

resource "aws_s3_bucket_cors_configuration" "this" {
  for_each = { for k, v in local.resolved_buckets : k => v if v.enable_cors }
  bucket   = aws_s3_bucket.this[each.key].id
  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "PUT", "POST"]
    allowed_origins = ["*"]
    expose_headers  = ["ETag"]
    max_age_seconds = 3000
  }
}

resource "aws_s3_bucket_object_lock_configuration" "this" {
  for_each = { for k, v in local.resolved_buckets : k => v if v.enable_object_lock }
  bucket   = aws_s3_bucket.this[each.key].id
  depends_on = [aws_s3_bucket_versioning.this]
  rule {
    default_retention {
      mode = "GOVERNANCE"
      days = each.value.object_lock_days
    }
  }
}

resource "aws_s3_bucket_policy" "this" {
  for_each = { for k, v in local.resolved_buckets : k => v if v.bucket_policy != "" }
  bucket   = aws_s3_bucket.this[each.key].id
  policy   = each.value.bucket_policy
}
