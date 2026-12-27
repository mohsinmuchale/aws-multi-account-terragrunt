data "aws_caller_identity" "current" {}

resource "aws_iam_role" "eb_ec2" {
  name = "${var.application_name}-eb-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ec2.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_policy" "eb_ec2_s3_kms" {
  name        = "${var.application_name}-s3-kms-policy"
  description = "Allows EC2 instances to use KMS key for S3 SSE-KMS encryption"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "AllowS3KMSKeyUsage"
        Effect   = "Allow"
        Action   = [
          "kms:GenerateDataKey*",
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:DescribeKey",
          "kms:ReEncrypt*"
        ]
        Resource = [
          var.kms_key_arn,
          "arn:aws:kms:ap-south-1:304843876901:key/mrk-e71edc3b541f4e089e81a1068e74adc5"
        ]
      }
    ]
  })
  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "eb_ec2_s3_kms_attach" {
  role       = aws_iam_role.eb_ec2.name
  policy_arn = aws_iam_policy.eb_ec2_s3_kms.arn
}

# ---------------------------------------------------------
# APP S3 BUCKETS ACCESS
# ---------------------------------------------------------
resource "aws_iam_policy" "eb_ec2_app_s3" {
  name        = "${var.application_name}-app-s3-policy"
  description = "Allows EC2 instances to read and write to application S3 buckets"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "AllowAppS3BucketAccess"
        Effect   = "Allow"
        Action   = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          "arn:aws:s3:::*-mis-reports",
          "arn:aws:s3:::*-mis-reports/*",
          "arn:aws:s3:::*.policy.documents",
          "arn:aws:s3:::*.policy.documents/*"
        ]
      }
    ]
  })
  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "eb_ec2_app_s3_attach" {
  role       = aws_iam_role.eb_ec2.name
  policy_arn = aws_iam_policy.eb_ec2_app_s3.arn
}
# ---------------------------------------------------------
# CUSTOM SSM POLICY FOR EC2
# ---------------------------------------------------------
resource "aws_iam_policy" "eb_ec2_ssm" {
  name        = "${var.application_name}-ssm-policy"
  description = "Custom SSM, Patching, and Logging policy for EC2"
  
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "SSMCoreAndMessagesAccess"
        Effect = "Allow"
        Action = [
          "ssm:DescribeAssociation",
          "ssm:GetDeployablePatchSnapshotForInstance",
          "ssm:GetDocument",
          "ssm:DescribeDocument",
          "ssm:GetManifest",
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:ListAssociations",
          "ssm:ListInstanceAssociations",
          "ssm:PutInventory",
          "ssm:PutComplianceItems",
          "ssm:PutConfigurePackageResult",
          "ssm:UpdateAssociationStatus",
          "ssm:UpdateInstanceAssociationStatus",
          "ssm:UpdateInstanceInformation",
          "ssm:DescribePatchBaselines",
          "ssmmessages:CreateControlChannel",
          "ssmmessages:CreateDataChannel",
          "ssmmessages:OpenControlChannel",
          "ssmmessages:OpenDataChannel",
          "ec2messages:AcknowledgeMessage",
          "ec2messages:DeleteMessage",
          "ec2messages:FailMessage",
          "ec2messages:GetEndpoint",
          "ec2messages:GetMessages",
          "ec2messages:SendReply",
          "tag:GetResources"
        ]
        Resource = "*"
      },
      {
        Sid    = "SSMPatchBaselineAccess"
        Effect = "Allow"
        Action = [
          "ssm:DescribeEffectivePatchesForPatchBaseline",
          "ssm:GetPatchBaseline"
        ]
        Resource = "arn:aws:ssm:*:*:patchbaseline/*"
      },
      {
        Sid    = "AllowSessionLogPushToCentralBucket"
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:PutObjectAcl",
          "s3:GetBucketAcl",
          "s3:GetEncryptionConfiguration"
        ]
        Resource = [
          "arn:aws:s3:::tfs-centralized-ssm-session-logs",
          "arn:aws:s3:::tfs-centralized-ssm-session-logs/*",
          "arn:aws:s3:::tfs-centralized-ssm-patch-logs",
          "arn:aws:s3:::tfs-centralized-ssm-patch-logs/*"
        ]
      },
      {
        Sid    = "AllowCentralKMSForSessionLogs"
        Effect = "Allow"
        Action = [
          "kms:GenerateDataKey",
          "kms:Decrypt"
        ]
        Resource = "arn:aws:kms:ap-south-1:104091534245:key/mrk-d83675fab5154b18951186a593d5c342"
      }
    ]
  })

  tags = var.tags
}

# Attach the new custom SSM policy to the EC2 role
resource "aws_iam_role_policy_attachment" "eb_ec2_ssm_attach" {
  role       = aws_iam_role.eb_ec2.name
  policy_arn = aws_iam_policy.eb_ec2_ssm.arn
}

# ---------------------------------------------------------
# EXISTING EC2 MANAGED POLICIES
# ---------------------------------------------------------
resource "aws_iam_role_policy_attachment" "eb_ec2_web_tier" {
  role       = aws_iam_role.eb_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkWebTier"
}

resource "aws_iam_role_policy_attachment" "eb_ec2_worker_tier" {
  role       = aws_iam_role.eb_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkWorkerTier"
}

resource "aws_iam_instance_profile" "eb_ec2" {
  name = "${var.application_name}-eb-ec2-profile"
  role = aws_iam_role.eb_ec2.name
  tags = var.tags
}

#_______________________________abadded__

# Read only access to Amazon ECR
resource "aws_iam_role_policy_attachment" "eb_ec2_ecr_full_access" {
  role       = aws_iam_role.eb_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

# Required for SSM-managed instance connectivity
resource "aws_iam_role_policy_attachment" "eb_ec2_ssm_core" {
  role       = aws_iam_role.eb_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Required if you use Elastic Beanstalk multicontainer Docker
resource "aws_iam_role_policy_attachment" "eb_ec2_multicontainer_docker" {
  role       = aws_iam_role.eb_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkMulticontainerDocker"
}


#------------------------------------------

# ---------------------------------------------------------
# BEANSTALK SERVICE ROLE
# ---------------------------------------------------------
resource "aws_iam_role" "eb_service" {
  name = "${var.application_name}-eb-service-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "elasticbeanstalk.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "eb_service" {
  role       = aws_iam_role.eb_service.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkManagedUpdatesCustomerRolePolicy"
}

resource "aws_iam_role_policy_attachment" "eb_service_health" {
  role       = aws_iam_role.eb_service.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSElasticBeanstalkEnhancedHealth"
}

# ---------------------------------------------------------
# SECRETS MANAGER ACCESS FOR EC2
# ---------------------------------------------------------
resource "aws_iam_policy" "eb_secrets_access" {
  name        = "${var.application_name}-secrets-policy"
  description = "Allow EC2 instances to read Bancaedge application secrets"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "AllowReadSecrets"
        Effect   = "Allow"
        Action   = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [
          "arn:aws:secretsmanager:ap-south-1:*:secret:bancaedge/*",
          "arn:aws:secretsmanager:ap-south-1:*:secret:tfs/bancaedge/*",
          "arn:aws:secretsmanager:ap-south-1:*:secret:rds!*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "eb_secrets_attach" {
  role       = aws_iam_role.eb_ec2.name
  policy_arn = aws_iam_policy.eb_secrets_access.arn
}

# ---------------------------------------------------------
# EB DEPLOYMENT PERMISSIONS FOR TEKTON
# ---------------------------------------------------------
resource "aws_iam_policy" "tekton_eb_deployment" {
  name        = "${var.application_name}-${var.environment_name}-tekton-deploy-policy"
  description = "Complete permissions for Elastic Beanstalk deployments via Tekton"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ElasticBeanstalkFullAccess"
        Effect   = "Allow"
        Action   = "elasticbeanstalk:*"
        Resource = "*"
      },
      {
        Sid      = "CloudFormationFullAccess"
        Effect   = "Allow"
        Action   = "cloudformation:*"
        Resource = "*"
      },
      {
        Sid      = "AutoScalingReadOnly"
        Effect   = "Allow"
        Action   = "autoscaling:Describe*"
        Resource = "*"
      },
      {
        Sid    = "ManageBeanstalkAutoScalingProcesses"
        Effect = "Allow"
        Action = [
          "autoscaling:SuspendProcesses",
          "autoscaling:ResumeProcesses"
        ]
        # Resource = "arn:aws:autoscaling:ap-south-1:044909224738:autoScalingGroup:*:autoScalingGroupName/awseb-*"
        Resource = "arn:aws:autoscaling:ap-south-1:${data.aws_caller_identity.current.account_id}:autoScalingGroup:*:autoScalingGroupName/awseb-*" #changes made by shahryar
      },
      {
        Sid      = "EC2ReadOnly"
        Effect   = "Allow"
        Action   = "ec2:Describe*"
        Resource = "*"
      },
      {
        Sid      = "ELBReadOnly"
        Effect   = "Allow"
        Action   = "elasticloadbalancing:Describe*"
        Resource = "*"
      },
      {
        Sid    = "ECRAuthorizationToken"
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken"
        ]
        Resource = "*"
      },
      {
        Sid    = "ECRPullImages"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage"
        ]
        # Resource = "arn:aws:ecr:ap-south-1:044909224738:repository/*"
         Resource = "arn:aws:ecr:ap-south-1:${data.aws_caller_identity.current.account_id}:repository/*"  # changes made by shahryar
      },
      {
        Sid    = "S3DeploymentBucketsAccess"
        Effect = "Allow"
        Action = [
          "s3:Get*",
          "s3:List*",
          "s3:PutObject",
          "s3:PutObjectAcl"
        ]
        Resource = [
          "arn:aws:s3:::${var.deployment_bucket_name}",
          "arn:aws:s3:::${var.deployment_bucket_name}/*",
          "arn:aws:s3:::elasticbeanstalk-*",
          "arn:aws:s3:::elasticbeanstalk-*/*"
        ]
      }
    ]
  })
  tags = var.tags
}
resource "aws_iam_role_policy_attachment" "tekton_eb_deployment" {
  role       = var.tekton_role_name
  policy_arn = aws_iam_policy.tekton_eb_deployment.arn
}

