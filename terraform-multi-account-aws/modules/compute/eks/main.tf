data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

resource "aws_iam_policy" "lbc_additional_permissions" {
  name        = "${var.cluster_name}-lbc-additional"
  description = "Additional permissions for AWS Load Balancer Controller"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "elasticloadbalancing:DescribeListenerAttributes",
          "elasticloadbalancing:AddTags",
          "elasticloadbalancing:RemoveTags"
        ]
        Effect   = "Allow"
        Resource = "*"
      }
    ]
  })
}

# Create a Policy for KMS Access
resource "aws_iam_policy" "ebs_csi_kms_policy" {
  name        = "${var.cluster_name}-ebs-csi-kms"
  description = "Allow EBS CSI Driver to use KMS for volume encryption"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kms:CreateGrant",
          "kms:ListGrants",
          "kms:RevokeGrant",
          "kms:GenerateDataKey",
          "kms:Decrypt",
          "kms:GenerateDataKeyWithoutPlaintext",
          "kms:Encrypt",
          "kms:DescribeKey"
        ]
        Sid      = "AllowCrossAccountKMS"
        Resource = [var.external_kms_key_arn]
      }
    ]
  })
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name                                     = var.cluster_name
  kubernetes_version                       = var.cluster_version
  vpc_id                                   = var.vpc_id
  subnet_ids                               = var.subnet_ids
  enable_irsa                              = true
  endpoint_public_access                   = false
  enable_cluster_creator_admin_permissions = true

  # Lock the KMS key to keep customer-managed encryption active
  cloudwatch_log_group_kms_key_id = "arn:aws:kms:ap-south-1:140807855459:key/935239ca-b8e6-4f1d-8bc6-bb511040377d"

# --- TEMPORARY PUBLIC ACCESS UPDATE ---
#  endpoint_public_access       = true
#  endpoint_private_access      = true
#  endpoint_public_access_cidrs = ["0.0.0.0/0"]

  security_group_additional_rules = {
    ingress_allowed_cidrs = {
      description = "Allow specific CIDRs (Office/VPC) to communicate with the Cluster API"
      protocol    = "tcp"
      from_port   = 443
      to_port     = 443
      type        = "ingress"
      cidr_blocks = var.allowed_security_group_cidrs
    }

# 1. SYNCED: Allow all traffic from the cluster's own security group (EFA traffic fallback)
    ingress_self_all_traffic = {
      description = "Allows EFA traffic, which is not matched by CIDR rules."
      protocol    = "-1" # -1 means All traffic
      from_port   = 0
      to_port     = 0
      type        = "ingress"
      self        = true # References the cluster's own SG dynamically
    }

    # 2. SYNCED: Allow all traffic from Windows Bastion Host
    ingress_bastion_win = {
      description              = "bastion-win-sg"
      protocol                 = "-1"
      from_port                = 0
      to_port                  = 0
      type                     = "ingress"
      source_security_group_id = "sg-0a197d41e9c3a37c5" # Replace with actual bastion-win-sg ID if different
    }

    # 3. SYNCED: Allow PostgreSQL traffic from Vault RDS
    ingress_vault_rds = {
      description              = "vault-rds-sg"
      protocol                 = "tcp"
      from_port                = 5432
      to_port                  = 5432
      type                     = "ingress"
      source_security_group_id = "sg-023efc695fa12b0f9" # Replace with actual tfs-rds-vault-sg ID if different
    }
  }

  node_security_group_additional_rules = {
    # 1. Allow nodes to talk to each other (Critical for CNI/DNS)
    ingress_self_all = {
      description = "Node to node all ports/protocols"
      protocol    = "-1"
      from_port   = 0
      to_port     = 0
      type        = "ingress"
      self        = true
    }
    # 2. Allow nodes to reach the Internet (via NAT Gateway)
    egress_all = {
      description      = "Node all egress"
      protocol         = "-1"
      from_port        = 0
      to_port          = 0
      type             = "egress"
      cidr_blocks      = ["0.0.0.0/0"]
    }
  }

  # Add-ons
  addons = {
    coredns = {
      most_recent = true
    }
    eks-pod-identity-agent = {
      before_compute = true
      most_recent    = true
    }
    kube-proxy = {
      most_recent = true
    }
    vpc-cni = {
      before_compute = true
      most_recent    = true
    }
    aws-ebs-csi-driver = {
      most_recent              = true
      service_account_role_arn = module.ebs_csi_irsa_role.iam_role_arn
    }
    snapshot-controller = {
      most_recent = true
    }
    aws-secrets-store-csi-driver-provider = {
      most_recent = true
    }
    metrics-server = {
      most_recent = true
    }
  }

  # Authentication
  access_entries = {
    sre_admin = {
      principal_arn = var.sre_admin_role_arn
      policy_associations = {
        admin = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = { type = "cluster" }
        }
      }
    }
    # 2. ADDED: Granting your execution role cluster-wide Admin access
    terraform_execution_role = {
      principal_arn = "arn:aws:iam::140807855459:role/aws-reserved/sso.amazonaws.com/ap-south-1/AWSReservedSSO_TFS-AdministratorAccess_aac710f5e6c07328"
      policy_associations = {
        cluster_admin = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = { type = "cluster" }
        }
      }
    }
    lead = {
      principal_arn = var.lead_role_arn
      policy_associations = {
        view = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSViewPolicy"
          access_scope = { namespaces = ["orbit"], type = "namespace" }
        }
      }
    }
  }

  # Managed Node Groups
  eks_managed_node_groups = {
    # SRE node group
#    sre = {
#      name           = "${var.cluster_name}-sre"
#      subnet_ids     = var.new_subnet_ids
#      instance_types = [var.sre_instance_type]
#      min_size       = var.sre_min_capacity
#      max_size       = var.sre_max_capacity
#      default_size   = var.sre_desired_capacity # Fallback name support matching versions
#      desired_size   = var.sre_desired_capacity
#      capacity_type  = "ON_DEMAND"
#      ami_type       = "AL2023_x86_64_STANDARD"
#      ami_release_version = "1.35.6-20260709"
#      labels         = var.sre_node_labels
#      taints         = {}

    # Enforces native EKS launch blueprints to clear cross-account handshakes
#      use_custom_launch_template = true
#      suspended_processes = ["AZRebalance"]

#      # LOCKED: Pinning to exact running version prevents in-place AMI rolling updates
#      ami_release_version = "1.35.6-20260709"

    # Fixes the SRE/APP naming limit bug by setting a hardcoded, short prefix
#      iam_role_name = "eks-node-sre-prod"

#      block_device_mappings = {
#        xvda = {
#          device_name = "/dev/xvda"
#          ebs = {
#            volume_size           = var.sre_volume_size
#            volume_type           = "gp3"
#            encrypted             = true
#            kms_key_id            = "arn:aws:kms:ap-south-1:104091534245:key/mrk-ef85582ea34a412098efd3cdb7d51d2d"
#            delete_on_termination = true
#            iops                  = 3000
#            throughput            = 125
#          }
#        }
#      }
#      iam_role_additional_policies = {
#        AmazonEBSCSIDriverPolicy     = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
#        AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
#        AmazonEKS_CNI_Policy         = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
#      }
#    },

    # App node group
#    app = {
#      name           = "${var.cluster_name}-app"
#      subnet_ids     = var.new_subnet_ids
#      instance_types = [var.app_instance_type]
#      min_size       = var.app_min_capacity
#      max_size       = var.app_max_capacity
#      default_size   = var.app_desired_capacity
#      desired_size   = var.app_desired_capacity
#      capacity_type  = "ON_DEMAND"
#      ami_type       = "AL2023_x86_64_STANDARD"
#      ami_release_version = "1.35.6-20260709"
#      labels         = var.app_node_labels

#      taints = {
#        namespace_taint = {
#          key    = "namespace"
#          value  = "orbit"
#          effect = "NO_SCHEDULE"
#        }
#      }

   # Enforces native EKS launch blueprints to clear cross-account handshakes
#      use_custom_launch_template = true
#      suspended_processes = ["AZRebalance"]
     
#     # LOCKED: Pinning to exact running version prevents in-place AMI rolling updates
#      ami_release_version = "1.35.6-20260709"

# Fixes the SRE/APP naming limit bug by setting a hardcoded, short prefix
#      iam_role_name = "eks-node-app-prod"

#      block_device_mappings = {
#        xvda = {
#          device_name = "/dev/xvda"
#          ebs = {
#            volume_size           = var.app_volume_size
#            volume_type           = "gp3"
#            encrypted             = true
#            kms_key_id            = "arn:aws:kms:ap-south-1:104091534245:key/mrk-ef85582ea34a412098efd3cdb7d51d2d"
#            delete_on_termination = true
#            iops                  = 3000
#            throughput            = 125
#          }
#        }
#      }
#      iam_role_additional_policies = {
#        AmazonEBSCSIDriverPolicy     = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
#        AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
#        AmazonEKS_CNI_Policy         = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
#      }
#    }
#  }

# tags = var.TAGS

# ===============================================================
    # NEW GREEN GROUPS (LAUNCHES EXCLUSIVELY ON 3 NEW SUBNETS)
    # ===============================================================
#    sre_new = {
#      name                = "${var.cluster_name}-sre-new"
#      subnet_ids          = var.new_subnet_ids # <-- BOUND TO 3 NEW SUBNETS
#      instance_types      = [var.sre_instance_type]
#      min_size            = var.sre_min_capacity
#      max_size            = var.sre_max_capacity
#      default_size        = var.sre_desired_capacity
#      desired_size        = var.sre_desired_capacity
#      capacity_type       = "ON_DEMAND"
#      ami_type            = "AL2023_x86_64_STANDARD"
#      ami_release_version = "1.35.6-20260625"
#      labels              = merge(var.sre_node_labels, { tier = "new", role = "sre-new" })
#      taints              = {}
#
#      use_custom_launch_template = true
#      suspended_processes        = ["AZRebalance"]

#      block_device_mappings = {
#        xvda = {
#          device_name = "/dev/xvda"
#          ebs = {
#            volume_size           = var.sre_volume_size
#            volume_type           = "gp3"
#            encrypted             = true
#            kms_key_id            = "alias/aws/ebs"
#            delete_on_termination = true
#            iops                  = 3000
#            throughput            = 125
#          }
#        }
#      }
#      iam_role_additional_policies = {
#        AmazonEBSCSIDriverPolicy     = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
#        AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
#        AmazonEKS_CNI_Policy         = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
#      }
#    },

    app_new = {
      name                = "${var.cluster_name}-app-new"
      subnet_ids          = var.new_subnet_ids # <-- BOUND TO 3 NEW SUBNETS
      instance_types      = var.app_instance_types
      min_size            = var.app_min_capacity
      max_size            = var.app_max_capacity
      default_size        = var.app_desired_capacity
      desired_size        = var.app_desired_capacity
      capacity_type       = "SPOT"
      ami_type            = "AL2023_x86_64_STANDARD"
      ami_release_version = "1.35.6-20260625"
      labels              = merge(var.app_node_labels, { tier = "new", role = "app-new" })

      taints = {
#        namespace_taint = {
#          key    = "namespace"
#          value  = "orbit"
#          effect = "NO_SCHEDULE"
#        }
      }

      use_custom_launch_template = true
      suspended_processes        = ["AZRebalance"]

      block_device_mappings = {
        xvda = {
          device_name = "/dev/xvda"
          ebs = {
            volume_size           = var.app_volume_size
            volume_type           = "gp3"
            encrypted             = true
            kms_key_id            = "alias/aws/ebs"
            delete_on_termination = true
            iops                  = 3000
            throughput            = 125
          }
        }
      }
      iam_role_additional_policies = {
        AmazonEBSCSIDriverPolicy     = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
        AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
        AmazonEKS_CNI_Policy         = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
      }
    }
  }

  tags = var.TAGS

  # FORCE SEQUENCING: Wait for user roles to exist before touching EKS module
  depends_on = [
    aws_iam_role.sre_admin,
    aws_iam_role.lead_developer,
    aws_iam_service_linked_role.eks_nodegroup
  ]
}

# IRSA Role for EBS CSI Driver
module "ebs_csi_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "5.7.0"

  role_name_prefix      = "${var.cluster_name}-ebs-csi"
  attach_ebs_csi_policy = true
  role_policy_arns = {
    kms_access = aws_iam_policy.ebs_csi_kms_policy.arn
  }
  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:ebs-csi-controller-sa"]
    }
  }

  tags = var.TAGS
}

# IRSA Role for AWS Load Balancer Controller
module "lb_controller_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "5.7.0"

  role_name_prefix                       = "${var.cluster_name}-lb-controller"
  attach_load_balancer_controller_policy = true

  role_policy_arns = {
    additional = aws_iam_policy.lbc_additional_permissions.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:aws-load-balancer-controller"]
    }
  }

  tags = var.TAGS
}

# IRSA Role for External DNS Controller
module "external_dns_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "5.7.0"

  role_name_prefix              = "${var.cluster_name}-external-dns"
  attach_external_dns_policy    = true
  external_dns_hosted_zone_arns = ["arn:aws:route53:::hostedzone/*"]

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:external-dns"]
    }
  }

  tags = var.TAGS
}

# KMS Key for EKS Node Group EBS Volume Encryption
resource "aws_kms_key" "eks_node_encryption_key" {
  description             = "KMS Key for EKS Node Group EBS Volumes"
  deletion_window_in_days = 30
  enable_key_rotation     = true
  
  policy = jsonencode({
    Version = "2012-10-17"
    Id      = "eks-ebs-key-policy"
    Statement = [
      {
        Sid    = "AllowRootAndDeploymentRoleFullAccess"
        Effect = "Allow"
        Principal = {
          AWS = [
            "arn:aws:iam::140807855459:root",
            "arn:aws:iam::140807855459:role/tfs-workload-saas-india-prod-orbit-role"
          ]
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowAttachmentAndVolumeEncryptionForEC2Services"
        Effect = "Allow"
        Principal = {
          AWS = "*"
        }
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:DescribeKey"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:CallerAccount" = "140807855459"
            "kms:ViaService"    = "ec2.ap-south-1.amazonaws.com"
          }
        }
      },
      {
        Sid    = "AllowAutoScalingToCreateGrants"
        Effect = "Allow"
        Principal = {
          AWS = "*"
        }
        Action = [
          "kms:CreateGrant"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:CallerAccount" = "140807855459"
            "kms:ViaService"    = "ec2.ap-south-1.amazonaws.com"
          }
          Bool = {
            "kms:GrantIsForAWSResource" = "true"
          }
        }
      }
    ]
  })

  tags = var.TAGS
}

######## logs enabled configuration ######

# 1. IAM Role to allow CloudWatch Logs to write to Kinesis Firehose
resource "aws_iam_role" "cloudwatch_to_firehose" {
  count = var.firehose_stream_arn != null ? 1 : 0
  name  = "${var.cluster_name}-cw-to-firehose-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "logs.${data.aws_region.current.name}.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "cloudwatch_to_firehose" {
  count = var.firehose_stream_arn != null ? 1 : 0
  name  = "${var.cluster_name}-cw-to-firehose-policy"
  role  = aws_iam_role.cloudwatch_to_firehose[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["firehose:PutRecord", "firehose:PutRecordBatch"]
      Resource = var.firehose_stream_arn
    }]
  })
}

# 2. Subscription Filter attached to EKS Control Plane Log Group
resource "aws_cloudwatch_log_subscription_filter" "eks_control_plane" {
  count           = var.firehose_stream_arn != null ? 1 : 0
  name            = "${var.cluster_name}-to-central-s3"
  log_group_name  = "/aws/eks/${var.cluster_name}/cluster"
  filter_pattern  = "" # Blank pattern captures all log events
  destination_arn = var.firehose_stream_arn
  role_arn        = aws_iam_role.cloudwatch_to_firehose[0].arn

  depends_on = [aws_iam_role_policy.cloudwatch_to_firehose]
}

#resource "aws_kms_grant" "asg_cross_account_grant" {
#  name              = "tfs-orbit-asg-kms-grant"
#  key_id            = var.external_kms_key_arn # Points to your central multi-region key ARN
#  grantee_principal = "arn:aws:iam::140807855459:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling"
#
#  operations = [
#    "Encrypt",
#    "Decrypt",
#    "ReEncryptFrom",
#    "ReEncryptTo",
#    "GenerateDataKey",
#    "GenerateDataKeyWithoutPlaintext",
#    "DescribeKey",
#    "CreateGrant"
#  ]
#}
