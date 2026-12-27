locals {
  # 1. HASHICORP BEST PRACTICE: Flatten nested structures into a flat list first
  flat_instances_list = flatten([
    for group_key, group in var.instances : [
      for i in range(coalesce(group.instance_count, 1)) : {
        # Create a unique, deterministic identifier for Terraform state
        resource_key = coalesce(group.instance_count, 1) > 1 ? "${group_key}-${format("%02d", i + 1)}" : group_key

        group_key = group_key
        
        # 2. HASHICORP BEST PRACTICE: Use try() to safely attempt retrieval of optional nested maps, falling back to null.
        override = try(group.node_overrides[tostring(i + 1)], group.node_overrides[format("%02d", i + 1)], null)

        # 3. Explicitly evaluate overrides vs defaults cleanly
        instance_name = (
          try(group.node_overrides[tostring(i + 1)].instance_name, null) != null ? group.node_overrides[tostring(i + 1)].instance_name :
          try(group.node_overrides[format("%02d", i + 1)].instance_name, null) != null ? group.node_overrides[format("%02d", i + 1)].instance_name :
          coalesce(group.instance_count, 1) > 1 ? "${group.instance_name}-${format("%02d", i + 1)}" : group.instance_name
        )

        ami_id                  = try(group.node_overrides[tostring(i + 1)].ami_id, null) != null ? group.node_overrides[tostring(i + 1)].ami_id : try(group.node_overrides[format("%02d", i + 1)].ami_id, group.ami_id)
        instance_type           = try(group.node_overrides[tostring(i + 1)].instance_type, null) != null ? group.node_overrides[tostring(i + 1)].instance_type : try(group.node_overrides[format("%02d", i + 1)].instance_type, group.instance_type)
        volume_size             = try(group.node_overrides[tostring(i + 1)].volume_size, null) != null ? group.node_overrides[tostring(i + 1)].volume_size : try(group.node_overrides[format("%02d", i + 1)].volume_size, group.volume_size)
        disable_api_termination = try(group.node_overrides[tostring(i + 1)].disable_api_termination, null) != null ? group.node_overrides[tostring(i + 1)].disable_api_termination : try(group.node_overrides[format("%02d", i + 1)].disable_api_termination, group.disable_api_termination)
        iam_instance_profile    = try(group.node_overrides[tostring(i + 1)].iam_instance_profile, null) != null ? group.node_overrides[tostring(i + 1)].iam_instance_profile : try(group.node_overrides[format("%02d", i + 1)].iam_instance_profile, group.iam_instance_profile)

        # Handle Subnet Round-Robin Spreading cleanly
        subnet_id = (
          try(group.node_overrides[tostring(i + 1)].subnet_id, null) != null ? group.node_overrides[tostring(i + 1)].subnet_id :
          try(group.node_overrides[format("%02d", i + 1)].subnet_id, null) != null ? group.node_overrides[format("%02d", i + 1)].subnet_id :
          length(group.subnet_ids) > 0 ? group.subnet_ids[i % length(group.subnet_ids)] : group.subnet_id
        )

        # Merge base tags with node-specific tags safely
        tags = merge(
          group.tags,
          try(group.node_overrides[tostring(i + 1)].tags, {}),
          try(group.node_overrides[format("%02d", i + 1)].tags, {})
        )
      }
    ]
  ])

  # 4. HASHICORP BEST PRACTICE: Project the flat list into a map for the for_each block
  instances_map = {
    for item in local.flat_instances_list : item.resource_key => item
  }
}

resource "aws_security_group" "this" {
  for_each    = var.instances
  name        = "${each.value.instance_name}-sg"
  description = "Security group for ${each.value.instance_name}"
  vpc_id      = each.value.vpc_id

  dynamic "ingress" {
    for_each = each.value.security_group.ingress
    content {
      description     = ingress.value.description
      from_port       = ingress.value.from_port
      to_port         = ingress.value.to_port
      protocol        = ingress.value.protocol
      cidr_blocks     = ingress.value.cidr_blocks
      security_groups = ingress.value.security_groups
    }
  }

  dynamic "egress" {
    for_each = each.value.security_group.egress
    content {
      description     = egress.value.description
      from_port       = egress.value.from_port
      to_port         = egress.value.to_port
      protocol        = egress.value.protocol
      cidr_blocks     = egress.value.cidr_blocks
      security_groups = egress.value.security_groups
    }
  }

  tags = merge(
    {
      Name        = "${each.value.instance_name}-sg"
      Environment = var.environment
    },
    each.value.tags
  )
}

resource "aws_instance" "this" {
  for_each = local.instances_map

  ami                     = each.value.ami_id
  instance_type           = each.value.instance_type
  subnet_id               = each.value.subnet_id
  vpc_security_group_ids  = [aws_security_group.this[each.value.group_key].id]
  iam_instance_profile    = each.value.iam_instance_profile != null ? each.value.iam_instance_profile : var.iam_instance_profile_name
  disable_api_termination = each.value.disable_api_termination

  root_block_device {
    volume_size = each.value.volume_size
    encrypted   = true
    kms_key_id  = var.kms_key_arn
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 enforced natively
    http_put_response_hop_limit = 2
  }

  tags = merge(
    {
      "Managed By"  = "Terragrunt"
      Environment   = var.environment
      Name          = each.value.instance_name
      instance_name = each.value.instance_name
    },
    each.value.tags
  )
}
