# 1. Velero IAM Policy
resource "aws_iam_policy" "velero_policy" {
  name        = "${var.cluster_name}-velero-policy"
  description = "Permissions for Velero to access existing S3 bucket and manage Snapshots"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # EC2 Permissions (For EBS Snapshots)
      {
        Action = [
          "ec2:DescribeVolumes",
          "ec2:DescribeSnapshots",
          "ec2:CreateTags",
          "ec2:CreateVolume",
          "ec2:CreateSnapshot",
          "ec2:DeleteSnapshot"
        ]
        Effect   = "Allow"
        Resource = "*"
      },
      # S3 Permissions
      {
        Action = [
          "s3:GetObject",
          "s3:DeleteObject",
          "s3:PutObject",
          "s3:AbortMultipartUpload",
          "s3:ListMultipartUploadParts"
        ]
        Effect   = "Allow"
        Resource = "arn:aws:s3:::${var.velero_s3_bucket_name}/*"
      },
      {
        Action = [
          "s3:ListBucket"
        ]
        Effect   = "Allow"
        Resource = "arn:aws:s3:::${var.velero_s3_bucket_name}"
      }
    ]
  })
}

# 2. IAM Role (IRSA)
module "velero_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "5.7.0"

  role_name_prefix = "${var.cluster_name}-velero"
  
  role_policy_arns = {
    velero_policy = aws_iam_policy.velero_policy.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      # Install in 'sre-tools' namespace
      namespace_service_accounts = ["sre-tools:velero-server"] 
    }
  }

  tags = var.TAGS
}
