variable "users" {
  type = list(object({
    user_name   = string
    given_name  = string
    family_name = string
    email       = string
  }))
  description = "List of users parsed from users.csv"
  default     = []
}

variable "groups" {
  type = list(object({
    group_name  = string
    description = string
  }))
  description = "List of groups parsed from groups.csv"
  default     = []
}