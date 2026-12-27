# =============================================================================
# 1. Frontend Gateway Role & Policy
# =============================================================================

# --- A. Trust Policy (Dynamic OIDC) ---
data "aws_iam_policy_document" "frontend_gateway_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    principals {
      type        = "Federated"
      identifiers = [module.eks.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${module.eks.oidc_provider}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

# --- B. The Role ---
resource "aws_iam_role" "frontend_gateway" {
  name               = "${var.cluster_name}-frontend-gateway"
  assume_role_policy = data.aws_iam_policy_document.frontend_gateway_trust.json

  tags = merge(var.TAGS, {
    Name = "${var.cluster_name}-frontend-gateway"
  })
}

# --- C. The Permission Policy ---
resource "aws_iam_policy" "frontend_gateway_s3" {
  name        = "${var.cluster_name}-frontend-gateway-s3"
  description = "Allow Frontend Gateway to download assets from S3"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "S3DownloadAccess"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          "arn:aws:s3:::tfs-orbit-frontend-gateway",
          "arn:aws:s3:::tfs-orbit-frontend-gateway/*"
        ]
      }
    ]
  })
}

# --- D. Attach Policy to Role ---
resource "aws_iam_role_policy_attachment" "frontend_gateway_attach" {
  role       = aws_iam_role.frontend_gateway.name
  policy_arn = aws_iam_policy.frontend_gateway_s3.arn
}


# =============================================================================
# 2. AWS Secret Manager Role (Vault)
# =============================================================================

# --- A. Trust Policy (Dynamic OIDC) ---
data "aws_iam_policy_document" "secret_manager_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    principals {
      type        = "Federated"
      identifiers = [module.eks.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${module.eks.oidc_provider}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "${module.eks.oidc_provider}:sub"
      values   = [
        "system:serviceaccount:*:vault",
        "system:serviceaccount:*:vault-auth"
      ]
    }
  }
}

# --- B. The Role ---
resource "aws_iam_role" "secret_manager" {
  name               = "${var.cluster_name}-aws-secret-manager"
  assume_role_policy = data.aws_iam_policy_document.secret_manager_trust.json

  tags = merge(var.TAGS, {
    Name = "${var.cluster_name}-aws-secret-manager"
  })
}

# --- C. The Permission Policy ---
resource "aws_iam_policy" "secret_manager_access" {
  name        = "${var.cluster_name}-secret-manager-access"
  description = "Allow Vault to read specific secrets"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [
          # We use the current account ID dynamically to keep it clean
#          "arn:aws:secretsmanager:ap-south-1:${data.aws_caller_identity.current.account_id}:secret:tfs-orbit/jumanji/vault-Uz5VTc",
          "arn:aws:secretsmanager:ap-south-1:${data.aws_caller_identity.current.account_id}:secret:tfs-orbit/config-server/token*"
        ]
      }
    ]
  })
}

# --- D. Attach Policy to Role ---
resource "aws_iam_role_policy_attachment" "secret_manager_attach" {
  role       = aws_iam_role.secret_manager.name
  policy_arn = aws_iam_policy.secret_manager_access.arn
}
