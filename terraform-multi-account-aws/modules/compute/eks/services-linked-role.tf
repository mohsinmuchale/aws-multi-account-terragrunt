resource "aws_iam_service_linked_role" "eks_nodegroup" {
  aws_service_name = "eks-nodegroup.amazonaws.com"
  description      = "Service-Linked Role required for EKS Managed Node Groups"
}
