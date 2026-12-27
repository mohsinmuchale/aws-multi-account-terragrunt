include "root" { path = find_in_parent_folders("root.hcl") }
terraform { source = "../../../../../../../modules/security/kms" }

inputs = {
  kms_keys = {
    "prod_tfs-sandbox-sre_ap-south-1_s3" = {
      description = "Sandbox SRE S3 KMS Key"
      policy_json = file("${get_terragrunt_dir()}/policies/sandbox_s3.json")
    },
    "prod_tfs-sandbox-sre_ap-south-1_ec2" = {
      description = "Sandbox SRE EC2 KMS Key"
      policy_json = file("${get_terragrunt_dir()}/policies/sandbox_ec2.json")
    },
    "prod_tfs-sandbox-sre_ap-south-1_ecr" = {
      description = "Sandbox SRE ECR KMS Key"
      policy_json = file("${get_terragrunt_dir()}/policies/sandbox_ecr.json")
    },
    "prod_tfs-sandbox-sre_ap-south-1_rds" = {
      description = "Sandbox SRE RDS KMS Key"
      policy_json = file("${get_terragrunt_dir()}/policies/sandbox_rds.json")
    }
  }
}
