output "environment_urls" {
  value = { for k, v in module.beanstalk_apps : k => v.endpoint_url }
}

output "application_arns" {
  value = { for k, v in module.beanstalk_apps : k => v.application_arn }
}

data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}
