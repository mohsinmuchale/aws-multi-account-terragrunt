# SRE Tools
resource "kubernetes_namespace" "sre_tools" {
  metadata {
    name = "sre-tools"
    labels = {
      name = "sre-tools"
      team = "sre"
    }
  }

  # Wait for cluster to be active
  depends_on = [
    module.eks
  ]
}

# app
resource "kubernetes_namespace" "orbit" {
  metadata {
    name = "orbit"
    labels = {
      name = "orbit"
      team = "orbit"
    }
  }

   depends_on = [
    module.eks
  ]
 }

