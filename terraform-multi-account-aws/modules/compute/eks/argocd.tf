resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  namespace        = "sre-tools"
  create_namespace = false
  version          = "9.5.21"

  values = [
    yamlencode({
      # GLOBAL CONFIGURATION
      global = {
        nodeSelector = {
          nodeType = "sre"
        }
      },

      # Server Access Configuration
      server = {
        service = {
          type = "ClusterIP"
        }
      },

      # ArgoCD CONFIGS
      configs = {
        params = {
          "server.insecure" = "true"
        }
      }

      # Redis config (optional)
      # redis = {
      #   tolerations = [
      #     {
      #       key      = "namespace"
      #       operator = "Equal"
      #       value    = "sre"
      #       effect   = "NoSchedule"
      #     }
      #   ]
      # }
    })
  ]

  depends_on = [
    kubernetes_namespace.sre_tools
  ]
}
