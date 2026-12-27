resource "aws_kms_grant" "autoscaling_ebs" {
  name              = "autoscaling-ebs-grant"
  key_id            = var.kms_key_arn
  grantee_principal = var.autoscaling_role_arn

  operations = [
    "Encrypt",
    "Decrypt",
    "ReEncryptFrom",
    "ReEncryptTo",
    "GenerateDataKey",
    "GenerateDataKeyWithoutPlaintext",
    "DescribeKey",
    "CreateGrant"
  ]
}