locals {
  # 1. Flatten all policy attachments (AWS Managed + Customer Managed) into a single map
  role_policy_attachments = flatten([
    for role_key, role in var.roles : [
      for policy_arn in concat(
        try(role.aws_managed_policy_arns, []),
        try(role.custom_policy_arns, [])
      ) : {
        attachment_key = "${role_key}-${md5(policy_arn)}"
        role_key       = role_key
        policy_arn     = policy_arn
      }
    ]
  ])

  # 2. Flatten inline policies pointing to local JSON files
  role_inline_policies = flatten([
    for role_key, role in var.roles : [
      for policy_name, policy_file in try(role.inline_policies, {}) : {
        inline_key  = "${role_key}-${policy_name}"
        role_key    = role_key
        policy_name = policy_name
        policy_file = policy_file
      }
    ]
  ])
}

# -----------------------------------------------------------------------------
# CUSTOMER MANAGED POLICIES
# -----------------------------------------------------------------------------
resource "aws_iam_policy" "custom" {
  for_each    = var.custom_managed_policies
  name        = each.value.name
  description = each.value.description
  
  # Read JSON dynamically from the terragrunt execution directory
  policy = file("${path.cwd}/${each.value.policy_file}")
  
  tags = merge(
    {
      Environment  = var.environment
      "Managed By" = "Terragrunt"
    },
    each.value.tags
  )
}

# -----------------------------------------------------------------------------
# IAM ROLES
# -----------------------------------------------------------------------------
resource "aws_iam_role" "this" {
  for_each             = var.roles
  name                 = each.value.role_name
  description          = each.value.description
  
  # Read Trust Policy JSON dynamically
  assume_role_policy   = file("${path.cwd}/${each.value.trust_policy_file}")
  max_session_duration = each.value.max_session_duration

  tags = merge(
    {
      Environment  = var.environment
      "Managed By" = "Terragrunt"
    },
    each.value.tags
  )
}

# Optional EC2 Instance Profile wrapper
resource "aws_iam_instance_profile" "this" {
  for_each = { for k, v in var.roles : k => v if try(v.create_instance_profile, false) }
  name     = aws_iam_role.this[each.key].name
  role     = aws_iam_role.this[each.key].name

  tags = merge(
    {
      Environment  = var.environment
      "Managed By" = "Terragrunt"
    },
    each.value.tags
  )
}

# Attach AWS & Customer Managed Policies to the Roles
resource "aws_iam_role_policy_attachment" "this" {
  for_each   = { for item in local.role_policy_attachments : item.attachment_key => item }
  role       = aws_iam_role.this[each.value.role_key].name
  policy_arn = each.value.policy_arn
  
  # Ensures custom policies are created before they are attached
  depends_on = [aws_iam_policy.custom] 
}

# Create and attach Inline Policies to the Roles
resource "aws_iam_role_policy" "this" {
  for_each = { for item in local.role_inline_policies : item.inline_key => item }
  name     = each.value.policy_name
  role     = aws_iam_role.this[each.value.role_key].name
  
  # Read Inline Policy JSON dynamically
  policy   = file("${path.cwd}/${each.value.policy_file}")
}
