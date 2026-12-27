# Terraform Multi-Account AWS Infrastructure (GitOps)

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.10-blueviolet?logo=terraform)](https://www.terraform.io/)
[![Terragrunt](https://img.shields.io/badge/Terragrunt-%3E%3D0.55-blue?logo=terraform)](https://terragrunt.gruntwork.io/)
[![AWS](https://img.shields.io/badge/AWS-Multi--Account-orange?logo=amazonaws)](https://aws.amazon.com/)
[![Tekton](https://img.shields.io/badge/CI%2FCD-Tekton-blue?logo=tekton)](https://tekton.dev/)

> A production-grade, GitOps-driven Terraform repository for managing multi-account AWS infrastructure using AWS Organizations, Tekton CI/CD pipelines.

---

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Folder Structure](#folder-structure)
- [Design Principles](#design-principles) 
- [Prerequisites](#prerequisites)
- [Getting Started](#getting-started)
- [GitOps CI/CD Configuration (Tekton)](#gitops-cicd-configuration-tekton)
- [Optional: Terragrunt for DRY Configuration](#optional-terragrunt-for-dry-configuration)
- [Usage Examples](#usage-examples)

---

## Overview

This repository implements a **multi-account AWS infrastructure** managed entirely through **GitOps principles**. All infrastructure changes are version-controlled, peer-reviewed via pull requests, and automatically applied through Tekton CI/CD pipelines.

### Key Features

- **Multi-Account Strategy** — Isolated AWS accounts for management, security, infra-services, devops, nonprod, and production
- **Terragrunt DRY Configuration** — Hierarchical config inheritance eliminates repetition across accounts/regions
- **GitOps Workflow** — Infrastructure changes flow through PRs with automated plan/apply cycles
- **Tekton CI/CD** — Kubernetes-native pipelines for Terragrunt plan, apply, and drift detection
- **Native S3 State Locking** — Leverages Terraform 1.10+ conditional writes (no DynamoDB required)
- **Cross-Account Access** — Secure IAM role assumption via IRSA (IAM Roles for Service Accounts)
- **Drift Detection** — Scheduled pipelines detect and alert on configuration drift
- **Dependency Management** — Terragrunt handles cross-stack dependencies and execution ordering

---



```

## Architecture


┌────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
│                                                      Turtlemint's AWS Organization                                                     │
├────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                                                                        │
│   ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐   │
│   │    Management    │  │    Security      │  │  Infrastructure  │  │      DevOps      │  │     Forensic     │  │      GenAI       │   │
│   │     Account      │  │       OU         │  │        OU        │  │        OU        │  │        OU        │  │        OU        │   │
│   ├──────────────────┤  ├──────────────────┤  ├──────────────────┤  ├──────────────────┤  ├──────────────────┤  ├──────────────────┤   │
│   │ • SCP Enforcement│  │ • Log Archive    │  │ • CloudOps Core  │  │ • CI/CD Delivery │  │ • Forensic       │  │                  │   │
│   │ • Org Billing    │  │ • Security Audit │  │ • Central Access │  │ • IaC Pipeline   │  │   Investigation  │  │ • AI Stuffs      │   │
│   │ • Account Factory│  │ • Backup Admins  │  │   Management(CAM)│  │   Orchestration  │  │ • Isolation Env  │  │                  │   │
│   │                  │  │ • Vault Storage  │  │ • Central KMS    │  │                  │  │                  │  │                  │   │
│   └──────────────────┘  └──────────────────┘  └──────────────────┘  └──────────────────┘  └──────────────────┘  └──────────────────┘   │
│                                                                                                                                        │
│   ┌────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐   │
│   │                                                          Workload OU                                                           │   │
│   ├────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┤   │
│   │                                                                                                                                │   │
│   │ ┌───────────────────────────────────────────────────────┐    ┌───────────────────────────────────────────────────────────────┐ │   │
│   │ │                     Turtlemint OU                     │    │                            SaaS OU                            │ │   │
│   │ ├───────────────────────────────────────────────────────┤    ├───────────────────────────────────────────────────────────────┤ │   │
│   │ │                                                       │    │                                                               │ │   │
│   │ │  ┌─────────────────────┐   ┌─────────────────────┐    │    │  ┌──────────────────────────┐   ┌──────────────────────────┐  │ │   │
│   │ │  │       Prod OU       │   │     Non-Prod OU     │    │    │  │      SaaS India OU       │   │       SaaS UAE OU        │  │ │   │
│   │ │  ├─────────────────────┤   ├─────────────────────┤    │    │  ├──────────────────────────┤   ├──────────────────────────┤  │ │   │
│   │ │  │ • Production App    │   │ • Feature Testing   │    │    │  │ • Client Prod Tenants    │   │ • Client Prod Tenants    │  │ │   │
│   │ │  │ • Central Hub       │   │ • Staging Data      │    │    │  │ • Client Non-Prod Env    │   │ • Client Non-Prod Env    │  │ │   │
│   │ │  │ • Core Data Layer   │   │ • Shared Non-Prod   │    │    │  │                          │   │                          │  │ │   │
│   │ │  │ • SAP Workloads     │   │   Resources         │    │    │  │                          │   │                          │  │ │   │
│   │ │  └─────────────────────┘   └─────────────────────┘    │    │  └──────────────────────────┘   └──────────────────────────┘  │ │   │
│   │ │                                                       │    │                                                               │ │   │
│   │ └───────────────────────────────────────────────────────┘    └───────────────────────────────────────────────────────────────┘ │   │
│   │                                                                                                                                │   │
│   └────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘   │
│                                                                                                                                        │
│      ┌───────────────────────────────────────────────────────┐    ┌───────────────────────────────────────────────────────────────┐    │
│      │                     Sandbox OU                        │    │                          Suspend OU                           │    │
│      ├───────────────────────────────────────────────────────┤    ├───────────────────────────────────────────────────────────────┤    │
│      │ • Isolated R&D Accounts                               │    │ • Decommissioned Accounts Quarantine                          │    │
│      │ • Disposable Developer Workspaces                     │    │ • Frozen IAM Policies & Restricted Access                     │    │
│      └───────────────────────────────────────────────────────┘    └───────────────────────────────────────────────────────────────┘    │
│                                                                                                                                        │
└────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘


```
---





## Folder Structure

```

terraform-multi-account-aws/                # Root directory
├── README.md
├── environments/                            # Per-account, per-environment configurations
│   ├── DevOps/                              # OU Name
│   │   ├── tfs-devops-cicd-delivery/        # AWS Account Name
│   │   │   ├── account.hcl    
|   |   |   ├── global/
|   |   |   |   ├── iam/
|   |   |   |   |   ├── roles/
|   |   |   |   |   ├── policies/
|   |   |   |   ├── cloudfront/
│   │   │   ├── ap-south-1/         
│   │   │   │   ├── compute/        
│   │   │   │   │   ├── ec2/
│   │   │   │   │   └── eks/
│   │   │   │   ├── container/
│   │   │   │   │   └── ecr/
│   │   │   │   ├── database/
│   │   │   │   │   └── rds/
│   │   │   │   ├── networking/
│   │   │   │   │   └── vpc/
│   │   │   │   ├── region.hcl     
│   │   │   │   └── storage/
│   │   │   │       └── s3/
│   │   │   └── ap-south-2/                  # Replicate setup hirarchy setup for another region
│   │   └── tfs-devops-iac-control/          # AWS Account Name
│   │       ├── account.hcl
|   |       ├── global/
|   |       |   ├── iam/
|   |       |   |   ├── roles/
|   |       |   |   ├── policies/
|   |       |   ├── cloudfront/
│   │       ├── ap-south-1/
│   │       │   ├── compute/
│   │       │   │   ├── ec2/
│   │       │   │   └── eks/
│   │       │   ├── container/
│   │       │   │   └── ecr/
│   │       │   ├── database/
│   │       │   │   └── rds/
│   │       │   ├── networking/
│   │       │   │   └── vpc/
│   │       │   ├── region.hcl
│   │       │   └── storage/
│   │       │       └── s3/
│   │       └── ap-south-2/
│   ├── Forensic/                            # OU Name
│   ├── GenAI/                               # OU Name
│   ├── Infrastructure/                      # OU Name
│   │   ├── tfs-infra-cam/                   # AWS Account Name
│   │   │   ├── account.hcl
|   |   |   ├── global/
|   |   |   |   ├── iam/
|   |   |   |   |   ├── roles/
|   |   |   |   |   ├── policies/
|   |   |   |   ├── cloudfront/
│   │   │   └── ap-south-1/
│   │   │       ├── compute/
│   │   │       │   ├── ec2/
│   │   │       │   └── eks/
│   │   │       ├── container/
│   │   │       │   └── ecr/
│   │   │       ├── database/
│   │   │       │   └── rds/
│   │   │       ├── networking/
│   │   │       │   └── vpc/
│   │   │       ├── region.hcl
│   │   │       └── storage/
│   │   │           └── s3/
│   │   ├── tfs-infra-cloudops/              # AWS Account Name
│   │   │   ├── account.hcl
|   |   |   ├── global/
|   |   |   |   ├── iam/
|   |   |   |   |   ├── roles/
|   |   |   |   |   ├── policies/
|   |   |   |   ├── cloudfront/
│   │   │   ├── ap-south-1/
│   │   │   │   ├── compute/
│   │   │   │   │   ├── ec2/
│   │   │   │   │   └── eks/
│   │   │   │   ├── container/
│   │   │   │   │   └── ecr/
│   │   │   │   ├── database/
│   │   │   │   │   └── rds/
│   │   │   │   ├── networking/
│   │   │   │   │   └── vpc/
│   │   │   │   ├── region.hcl
│   │   │   │   └── storage/
│   │   │   │       └── s3/
│   │   │   └── ap-south-2/
│   │   ├── tfs-infra-kms/                   # AWS Account Name
│   │   │   ├── account.hcl                  # Add role ARN of this account - this role will perform action for this account
|   |   |   ├── global/
|   |   |   |   ├── iam/
|   |   |   |   |   ├── roles/
|   |   |   |   |   ├── policies/
|   |   |   |   ├── cloudfront/
│   │   │   ├── ap-south-1/
│   │   │   │   ├── compute/
│   │   │   │   │   ├── ec2/
│   │   │   │   │   └── eks/
│   │   │   │   ├── container/
│   │   │   │   │   └── ecr/
│   │   │   │   ├── database/
│   │   │   │   │   └── rds/
│   │   │   │   ├── kms/                                                 # Central dir for all kms keys
│   │   │   │   │   ├── tfs-devops-cicd-delivery/                        # Account wise kms keys
│   │   │   │   │   │   ├── policies/
│   │   │   │   │   │   │   ├── tfs-devops-cicd-delivery-ec2.json       # Define key policy json for each key
│   │   │   │   │   │   │   ├── tfs-devops-cicd-delivery-eks.json
│   │   │   │   │   │   │   ├── tfs-devops-cicd-delivery-rds.json
│   │   │   │   │   │   │   └── tfs-devops-cicd-delivery-s3.json
│   │   │   │   │   │   └── terragrunt.hcl                              # Call defined key here
│   │   │   │   │   ├── tfs-sandbox-sre/                                
│   │   │   │   │   │   ├── policies/
│   │   │   │   │   │   │   ├── tfs-sandbox-sre-ec2.json
│   │   │   │   │   │   │   ├── tfs-sandbox-sre-eks.json
│   │   │   │   │   │   │   ├── tfs-sandbox-sre-rds.json
│   │   │   │   │   │   │   └── tfs-sandbox-sre-s3.json
│   │   │   │   │   │   └── terragrunt.hcl
│   │   │   │   │   └── tfs-workload-saas-india-prod-orbit/  
│   │   │   │   │       ├── policies/
│   │   │   │   │       │   ├── tfs-workload-saas-india-prod-orbit-ec2.json
│   │   │   │   │       │   ├── tfs-workload-saas-india-prod-orbit-eks.json
│   │   │   │   │       │   ├── tfs-workload-saas-india-prod-orbit-rds.json
│   │   │   │   │       │   └── tfs-workload-saas-india-prod-orbit-s3.json
│   │   │   │   │       └── terragrunt.hcl
│   │   │   │   ├── networking/
│   │   │   │   │   └── vpc/
│   │   │   │   ├── region.hcl
│   │   │   │   └── storage/
│   │   │   │       └── s3/
│   │   │   └── ap-south-2/
│   │   └── tfs-infra-observability/           # AWS Account Name
│   │       ├── account.hcl
|   |       ├── global/
|   |       |   ├── iam/
|   |       |   |   ├── roles/
|   |       |   |   ├── policies/
|   |       |   ├── cloudfront/
│   │       ├── ap-south-1/
│   │       │   ├── compute/
│   │       │   │   ├── ec2/
│   │       │   │   └── eks/
│   │       │   ├── container/
│   │       │   │   └── ecr/
│   │       │   ├── database/
│   │       │   │   └── rds/
│   │       │   ├── networking/
│   │       │   │   └── vpc/
│   │       │   ├── region.hcl
│   │       │   └── storage/
│   │       │       └── s3/
│   │       └── ap-south-2/
│   ├── Sandbox/                                 # OU Name                
│   │   └── tfs-sandbox-sre/                     # AWS Account Name
│   │       ├── account.hcl                      # Add role ARN of this account - this role will perform action for this account
|   |       ├── global/
|   |       |   ├── iam/
|   |       |   |   ├── roles/
|   |       |   |   ├── policies/
|   |       |   ├── cloudfront/
│   │       ├── ap-south-1/                      # Region
│   │       │   ├── compute/
│   │       │   │   ├── ec2/
│   │       │   │   │   └── terragrunt.hcl       # Conf file for EC2 per acc, per region
│   │       │   │   └── eks/
│   │       │   │       └── terragrunt.hcl       # Conf file for EKS per acc, per region
│   │       │   ├── container/
│   │       │   │   └── ecr
│   │       │   │       └── terragrunt.hcl       # Conf file for ECR per acc, per region
│   │       │   ├── database/
│   │       │   │   └── rds/
│   │       │   │       └── terragrunt.hcl       # Conf file for RDS per acc, per region
│   │       │   ├── networking/
│   │       │   │   └── vpc/
│   │       │   │       └── terragrunt.hcl       # Conf file for VPC per acc, per region
│   │       │   ├── region.hcl                   # Defion region in this file
│   │       │   └── storage/
│   │       │       └── s3/
│   │       │           └── terragrunt.hcl       # Conf file for S3 per acc, per region
│   │       └── ap-south-2/                      # Replicate the same things for another regions
│   ├── Security/                                # OU Name 
│   │   ├── tfs-security-audit/                  # AWS Account Name
│   │   │   ├── account.hcl
|   |   |   ├── global/
|   |   |   |   ├── iam/
|   |   |   |   |   ├── roles/
|   |   |   |   |   ├── policies/
|   |   |   |   ├── cloudfront/
│   │   │   ├── ap-south-1/
│   │   │   │   ├── compute/
│   │   │   │   │   ├── ec2/
│   │   │   │   │   └── eks/
│   │   │   │   ├── container/
│   │   │   │   │   └── ecr/
│   │   │   │   ├── database/
│   │   │   │   │   └── rds/
│   │   │   │   ├── networking/
│   │   │   │   │   └── vpc/
│   │   │   │   ├── region.hcl
│   │   │   │   └── storage/
│   │   │   │       └── s3/
│   │   │   └── ap-south-2/
│   │   ├── tfs-security-backup-admin/           # AWS Account Name
│   │   │   ├── account.hcl
|   |   |   ├── global/
|   |   |   |   ├── iam/
|   |   |   |   |   ├── roles/
|   |   |   |   |   ├── policies/
|   |   |   |   ├── cloudfront/
│   │   │   ├── ap-south-1/
│   │   │   │   ├── compute/
│   │   │   │   │   ├── ec2/
│   │   │   │   │   └── eks/
│   │   │   │   ├── container/
│   │   │   │   │   └── ecr/
│   │   │   │   ├── database/
│   │   │   │   │   └── rds/
│   │   │   │   ├── networking/
│   │   │   │   │   └── vpc/
│   │   │   │   ├── region.hcl
│   │   │   │   └── storage/
│   │   │   │       └── s3/
│   │   │   └── ap-south-2/
│   │   ├── tfs-security-backup-store/           # AWS Account Name
│   │   │   ├── account.hcl
|   |   |   ├── global/
|   |   |   |   ├── iam/
|   |   |   |   |   ├── roles/
|   |   |   |   |   ├── policies/
|   |   |   |   ├── cloudfront/
│   │   │   ├── ap-south-1/
│   │   │   │   ├── compute/
│   │   │   │   │   ├── ec2/
│   │   │   │   │   └── eks/
│   │   │   │   ├── container/
│   │   │   │   │   └── ecr/
│   │   │   │   ├── database/
│   │   │   │   │   └── rds/
│   │   │   │   ├── networking/
│   │   │   │   │   └── vpc/
│   │   │   │   ├── region.hcl
│   │   │   │   └── storage/
│   │   │   │       └── s3/
│   │   │   └── ap-south-2/
│   │   └── tfs-security-log-archive/            # AWS Account Name        
│   │       ├── account.hcl
|   |       ├── global/
|   |       |   ├── iam/
|   |       |   |   ├── roles/
|   |       |   |   ├── policies/
|   |       |   ├── cloudfront/
│   │       ├── ap-south-1/
│   │       │   ├── compute/
│   │       │   │   ├── ec2/
│   │       │   │   └── eks/
│   │       │   ├── container/
│   │       │   │   └── ecr/
│   │       │   ├── database/
│   │       │   │   └── rds/
│   │       │   ├── networking/
│   │       │   │   └── vpc/
│   │       │   ├── region.hcl
│   │       │   └── storage/
│   │       │       └── s3/
│   │       └── ap-south-2/
│   ├── Suspended/                               # OU Name 
│   │   └── suspended/                           # AWS Account Name
│   ├── Workload/                                # OU Name 
│   │   ├── saas/
│   │   │   ├── saasindia/
│   │   │   │   ├── saasindianonprod/
│   │   │   │   └── saasindiaprod/
│   │   │   │       └── tfs-workload-saas-india-prod-orbit/              # AWS Account Name
│   │   │   │           ├── account.hcl
|   |   |   |           ├── global/
|   |   |   |           ├── iam/
|   |   |   |           |   ├── roles/
|   |   |   |           |   ├── policies/
|   |   |   |           ├── cloudfront/
│   │   │   │           ├── ap-south-1/
│   │   │   │           │   ├── compute/
│   │   │   │           │   │   ├── ec2/
│   │   │   │           │   │   └── eks/
│   │   │   │           │   ├── container/
│   │   │   │           │   │   └── ecr/
│   │   │   │           │   ├── database/
│   │   │   │           │   │   └── rds/
│   │   │   │           │   ├── networking/
│   │   │   │           │   │   └── vpc/
│   │   │   │           │   ├── region.hcl
│   │   │   │           │   └── storage/
│   │   │   │           │       └── s3/
│   │   │   │           └── ap-south-2/
│   │   │   └── saasuae/
│   │   └── turtlemint/
│   │       ├── nonprod/
│   │       └── prod/
│   └── tfs-mgmt-acc/                            # AWS Account Name
├── modules/                                     # Shared Modules ( Defined once) for each resources
│   ├── compute/
│   │   ├── ec2/
│   │   │   ├── main.tf
│   │   │   ├── outputs.tf
│   │   │   └── variables.tf
│   │   └── eks/
│   │       ├── app-iam-roles.tf
│   │       ├── argocd.tf
│   │       ├── main.tf
│   │       ├── main.txt
│   │       ├── namespace.tf
│   │       ├── output.tf
│   │       ├── services-linked-role.tf
│   │       ├── storageclass.tf
│   │       ├── user-roles.tf
│   │       ├── variables.tf
│   │       ├── velero.tf
│   │       └── version.tf
│   ├── container/
│   │   └── ecr/
│   │       ├── main.tf
│   │       ├── outputs.tf
│   │       └── variables.tf
│   ├── monitoring/
│   │   ├── cloudtrail/
│   │   └── cloudwatch/
│   ├── networking/
│   │   ├── route53/
│   │   ├── transit-gateway/
│   │   └── vpc/
│   │       ├── main.tf
│   │       ├── outputs.tf
│   │       └── variables.tf
│   ├── security/
│   │   ├── guardduty/
│   │   ├── iam-roles/
│   │   ├── kms/
│   │   │   ├── main.tf
│   │   │   ├── outputs.tf
│   │   │   └── variables.tf
│   │   └── security-groups/
│   └── storage/
│       ├── rds/
│       │   ├── main.tf
│       │   ├── outputs.tf
│       │   └── variables.tf
│       └── s3/
│           ├── main.tf
│           ├── outputs.tf
│           └── variables.tf
└── root.hcl                                        # Master hcl file - defined bucket for dynamic state mgmt


```

---





### 1. Account Separation (AWS Organizations)
```
| Organizational Unit (OU) | Account | AWS Account ID | Purpose |
| :--- | :--- | :--- | :--- |
|
| **Root (Management)** | `tfs-mgmt-acc` | `835590170314` | AWS Organizations root, Control Tower, SCPs, consolidated billing |
|
| **Security**       | `tfs-security-log-archive`   | `874777258749` | Central log aggregation (CloudTrail, Config, VPC Flow Logs) in S3 |
| **Security**       | `tfs-security-audit`         | `278835132054` | Cross-account auditing, GuardDuty, Security Hub, IAM Access Analyzer |
| **Security**       | `tfs-security-backup-admin`  | `489592802981` | Central management of backup policies and multi-account schedules |
| **Security**       | `tfs-security-backup-store`  | `930056746881` | Isolated cross-account backup vault storage |
|
| **Infrastructure** | `tfs-infra-cloudops`         | `159556887520` | Core network routing, transit gateways, and shared monitoring |
| **Infrastructure** | `tfs-infra-cam`              | `809904170163` | Central Access Management, Identity Center delegated administration |
| **Infrastructure** | `tfs-infra-kms`              | `104091534245` | Centralized Key Management Service (KMS) |
|
| **DevOps**         | `tfs-devops-cicd-delivery`   | `327936092573` | Application build/deploy runners |
| **DevOps**         | `tfs-devops-iac-control`     | `030069488566` | IaC automation runners and Terraform state deployment storage |
|
| **Sandbox**        | `tfs-sandbox-sre`            | `840986438183` | Isolated scratchpad for research, and disposable workspaces|
|
| **Forensic**       | `tfs-forensic-<>`            | `000000000022` | Isolated environments for incident response and security analysis |
|
| **Suspend**        | `tfs-suspend-<>`             | `000000000023` | Quarantine holding area for decommissioned or compromised accounts |
|
| **Workload/Turtlemint/Prod**     | `tfs-workload-prod-turtlemint`  | `000000000011` | Core production application workloads |
| **Workload/Turtlemint/Prod**     | `tfs-workload-prod-hub`         | `000000000012` | Central API gateway routing |
| **Workload/Turtlemint/Prod**     | `tfs-workload-prod-data`        | `000000000013` | Production data layer |
| **Workload/Turtlemint/Prod**     | `tfs-workload-prod-sap`         | `000000000014` | Dedicated hosting for corporate SAP systems |
| **Workload/Turtlemint/NonProd**  | `tfs-workload-nonprod-feature`  | `000000000015` | Developer staging, QA environments, and feature-branch testing |
| **Workload/Turtlemint/NonProd**  | `tfs-workload-nonprod-data`     | `000000000016` | Database layer for testing environment |
|
| **Workload/SaaS/SaaSIndia/SaaSIndiaProd**     | `tfs-workload-saas-india-prod-orbit`       | `140807855459` | Production for domestic enterprise clients |
| **Workload/SaaS/SaaSIndia/SaaSIndia/NonProd** | `tfs-workload-saas-india-nonprod-<client>` | `000000000018` | UAT isolation for domestic enterprise clients |
| **Workload/SaaS/UAE Prod**                    | `tfs-workload-saas-uae-prod-<client>`      | `000000000019` | Production for Middle East clients |
| **Workload/SaaS/UAE NonProd**                 | `tfs-workload-saas-uae-nonprod-<client>`   | `000000000020` | Staging and UAT isolation for Middle East clients 


```


### 2. Manual Steps

```
Switch to resources .hcl dir  → terragrunt init
                                        ↓
                                terragrunt Plan
                                        ↓
                                terragrunt Apply
```


### 3. GitOps Workflow [ In Progress!]

```
Developer → PR (feature branch) → terraform plan (automated)
                                        ↓
                              Review plan output in PR comment
                                        ↓
                              Approve & Merge → terraform apply (automated)
```
