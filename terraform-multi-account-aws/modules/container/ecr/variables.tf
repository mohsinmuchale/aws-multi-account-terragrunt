variable "repository_name" {
  description = "Name of the ECR repository"
  type        = string
}

variable "environment" {
  description = "Environment tag (e.g. tfs-sandbox-sre)"
  type        = string
}

# ---------------------------------------------------------------------------
# Tag mutability
# ---------------------------------------------------------------------------
variable "image_tag_mutability" {
  description = "Whether image tags can be overwritten. Valid values: MUTABLE or IMMUTABLE"
  type        = string
  default     = "IMMUTABLE"

  validation {
    condition     = contains(["MUTABLE", "IMMUTABLE"], var.image_tag_mutability)
    error_message = "image_tag_mutability must be either \"MUTABLE\" or \"IMMUTABLE\"."
  }
}

# Mutable tag exclusions only apply (and are only valid) when mutability is IMMUTABLE.
# This lets you keep the repo IMMUTABLE overall but allow specific tag patterns
# (e.g. "latest", "dev-*") to remain mutable.
variable "mutable_tag_exclusions" {
  description = "List of tag prefixes that remain mutable even when image_tag_mutability is IMMUTABLE. Leave empty to apply IMMUTABLE/MUTABLE uniformly with no exceptions."
  type        = list(string)
  default     = []
}

# ---------------------------------------------------------------------------
# Scan on push
# ---------------------------------------------------------------------------
variable "scan_on_push" {
  description = "Whether images are scanned for vulnerabilities after being pushed to the repository"
  type        = bool
  default     = true
}

# ---------------------------------------------------------------------------
# Cross-account KMS encryption
# ---------------------------------------------------------------------------
variable "kms_key_arn" {
  description = "ARN of the (cross-account) customer-managed KMS key used to encrypt images at rest in this repository"
  type        = string
}

# ---------------------------------------------------------------------------
# Lifecycle policy
# ---------------------------------------------------------------------------
# Two independent, mutually-aware switches:
#   - enable_lifecycle_policy_by_count : expire images beyond N most recent
#   - enable_lifecycle_policy_by_days  : expire images older than N days
# Either, both, or neither can be turned on. If both are on, both rules are
# added to the same lifecycle policy document (rulePriority 1 and 2).
variable "enable_lifecycle_policy_by_count" {
  description = "If true, expire images beyond the most recent N (see lifecycle_policy_image_count). Mutually exclusive in spirit with the day-based rule, but both can be enabled together if you want both constraints applied."
  type        = bool
  default     = false
}

variable "lifecycle_policy_image_count" {
  description = "Number of most-recent images to retain when enable_lifecycle_policy_by_count is true. Ignored otherwise."
  type        = number
  default     = 10

  validation {
    condition     = var.lifecycle_policy_image_count > 0
    error_message = "lifecycle_policy_image_count must be a positive integer."
  }
}

variable "enable_lifecycle_policy_by_days" {
  description = "If true, expire images older than lifecycle_policy_expire_days."
  type        = bool
  default     = false
}

variable "lifecycle_policy_expire_days" {
  description = "Number of days after which untagged/tagged images expire when enable_lifecycle_policy_by_days is true. Ignored otherwise."
  type        = number
  default     = 30

  validation {
    condition     = var.lifecycle_policy_expire_days > 0
    error_message = "lifecycle_policy_expire_days must be a positive integer."
  }
}

variable "lifecycle_policy_tag_status" {
  description = "Which images the lifecycle rules apply to: \"untagged\", \"tagged\", or \"any\". When \"tagged\", lifecycle_policy_tag_prefixes must be supplied."
  type        = string
  default     = "untagged"

  validation {
    condition     = contains(["untagged", "tagged", "any"], var.lifecycle_policy_tag_status)
    error_message = "lifecycle_policy_tag_status must be one of: untagged, tagged, any."
  }
}

variable "lifecycle_policy_tag_prefixes" {
  description = "Tag prefixes the lifecycle rules apply to when lifecycle_policy_tag_status = \"tagged\" (e.g. [\"v\", \"release-\"]). Ignored for untagged/any."
  type        = list(string)
  default     = []
}

# ---------------------------------------------------------------------------
# Cross-account / cross-IAM repository access (optional)
# ---------------------------------------------------------------------------

variable "force_delete" {
  description = "If true, allows Terraform to delete the repository even if it still contains images. Use with caution outside sandbox."
  type        = bool
  default     = false
}

