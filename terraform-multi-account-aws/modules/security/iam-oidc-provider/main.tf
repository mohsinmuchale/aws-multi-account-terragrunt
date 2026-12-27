resource "aws_iam_openid_connect_provider" "this" {
  url = var.provider_url

  client_id_list = var.audience

  tags = var.tags
}