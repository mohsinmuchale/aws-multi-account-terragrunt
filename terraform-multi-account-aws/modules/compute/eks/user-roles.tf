# Shared Trust Policy allowing entities within the account to assume these roles
data "aws_iam_policy_document" "user_role_trust_policy" {
  statement {
    actions = ["sts:AssumeRole"]
    effect  = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::140807855459:root"] 
    }
  }
}

# =============================================================
# 1. SRE Admin Role Definition
# =============================================================
resource "aws_iam_role" "sre_admin" {
  name               = "SREAdminRole"
  assume_role_policy = data.aws_iam_policy_document.user_role_trust_policy.json
  tags               = var.TAGS
}

# Full Admin Access for EKS Management via IAM
resource "aws_iam_role_policy_attachment" "sre_eks_admin" {
  role       = aws_iam_role.sre_admin.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# Optional: Add general administrator policy if your SREs manage underlying EC2/VPCs
resource "aws_iam_role_policy_attachment" "sre_full_admin" {
  role       = aws_iam_role.sre_admin.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}


# =============================================================
# 2. Lead Developer Role Definition
# =============================================================
resource "aws_iam_role" "lead_developer" {
  name               = "LeadDeveloperRole"
  assume_role_policy = data.aws_iam_policy_document.user_role_trust_policy.json
  tags               = var.TAGS
}

# Read-Only view access for EKS clusters via IAM
resource "aws_iam_role_policy_attachment" "lead_eks_readonly" {
  role       = aws_iam_role.lead_developer.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}
