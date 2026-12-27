resource "kubernetes_storage_class" "gp3" {
  metadata {
    name = "gp3"
    annotations = {
      "storageclass.kubernetes.io/is-default-class" = "true"
    }
  }

  storage_provisioner    = "ebs.csi.aws.com"
  volume_binding_mode    = "WaitForFirstConsumer"
  reclaim_policy         = "Delete"
  allow_volume_expansion = true

  parameters = {
    type      = "gp3"
    encrypted = "true"
    # This forces the volume to use your custom KMS key
    kmsKeyId  = var.external_kms_key_arn
  }

  # We must wait for the EKS cluster to exist before creating K8s resources
  depends_on = [
    module.eks
  ]
}
