# Fetch IAM Identity Center Instance automatically
data "aws_ssoadmin_instances" "this" {}

locals {
  identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]

  # Map users list using user_name as key
  users_map = {
    for user in var.users : user.user_name => user
  }

  # Map groups list using group_name as key
  groups_map = {
    for group in var.groups : group.group_name => group
  }
}

# Create IAM Identity Center Users independently
resource "aws_identitystore_user" "this" {
  for_each          = local.users_map
  identity_store_id = local.identity_store_id

  user_name    = each.value.user_name
  display_name = "${each.value.given_name} ${each.value.family_name}"

  name {
    given_name  = each.value.given_name
    family_name = each.value.family_name
  }

  emails {
    value   = each.value.email
    primary = true
  }
}

# Create IAM Identity Center Groups independently
resource "aws_identitystore_group" "this" {
  for_each          = local.groups_map
  identity_store_id = local.identity_store_id

  display_name = each.value.group_name

  # Treat empty spaces, empty strings, and "None" as null (no description)
  description = (
    length(trimspace(each.value.description)) > 0 && 
    lower(trimspace(each.value.description)) != "none"
  ) ? each.value.description : null
}