variable "provider_url" {
  description = "Secure HTTPS URL of the OpenID Connect provider"
  type        = string

  validation {
    condition     = can(regex("^https://", var.provider_url))
    error_message = "provider_url must start with https://"
  }
}

variable "audience" {
  description = "Client ID / Audience issued by the OIDC identity provider"
  type        = list(string)

  validation {
    condition     = length(var.audience) > 0
    error_message = "At least one audience must be specified."
  }
}

variable "tags" {
  description = "Tags for the IAM OIDC provider"
  type        = map(string)
  default     = {}
}