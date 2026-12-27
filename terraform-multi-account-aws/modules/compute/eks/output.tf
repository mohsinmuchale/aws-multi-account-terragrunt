# --- Cluster Identity ---
output "cluster_name" {
  description = "The name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "The endpoint for your EKS cluster"
  value       = module.eks.cluster_endpoint
}

output "cluster_ca_certificate" {
  description = "Base64 encoded certificate data required to communicate with the cluster"
  value       = module.eks.cluster_certificate_authority_data
}

output "cluster_security_group_id" {
  description = "Security group ID for the EKS cluster"
  value       = module.eks.cluster_security_group_id
}

# --- IAM & Auth ---
output "oidc_provider_arn" {
  description = "The ARN of the OIDC provider"
  value       = module.eks.oidc_provider_arn
}

output "ebs_csi_iam_role_arn" {
  description = "IAM Role ARN created for the EBS CSI Driver"
  value       = module.ebs_csi_irsa_role.iam_role_arn
}

# --- Storage & Compute ---
output "kms_key_arn" {
  description = "ARN of the custom KMS key used for node encryption"
  value       = aws_kms_key.eks_node_encryption_key.arn
}

output "node_group_names" {
  description = "List of all EKS managed node groups created"
  value       = keys(module.eks.eks_managed_node_groups)
}

# --- LB Controller ARN ---
output "lb_controller_role_arn" {
  description = "IAM Role ARN for AWS Load Balancer Controller"
  value       = module.lb_controller_irsa_role.iam_role_arn
}

# --- External DNS Controller ARN ---
output "external_dns_role_arn" {
  description = "IAM Role ARN for External DNS"
  value       = module.external_dns_irsa_role.iam_role_arn
}

# --- Velero IAM role ARN ---
output "velero_role_arn" {
  description = "IAM Role ARN for Velero"
  value       = module.velero_irsa_role.iam_role_arn
}

# --- Frontend Gateway IAM Role ---
output "frontend_gateway_role_arn" {
  description = "IAM Role ARN for Frontend Gateway"
  value       = aws_iam_role.frontend_gateway.arn
}


# --- Vault IAM Role ---
output "secret_manager_role_arn" {
  description = "IAM Role ARN for AWS Secret Manager (Vault)"
  value       = aws_iam_role.secret_manager.arn
}

# --- Operational Convenience ---
output "configure_kubectl" {
  description = "Command to update your local kubeconfig"
  value       = "aws eks update-kubeconfig --region ap-south-1 --name ${module.eks.cluster_name}"
}
