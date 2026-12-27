terraform {
#  required_version = ">= 1.5.0"
  required_version = ">= 1.5.7"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
#      version = "~> 6.0"
      version = "~> 6.2"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
#      version = "~> 2.30"
      version = "~> 2.38"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.1.1"
    }
  }
}
