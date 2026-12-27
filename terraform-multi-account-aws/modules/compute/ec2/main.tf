resource "aws_security_group" "this" {
  for_each    = var.instances
  name        = "${each.value.instance_name}-sg"
  description = "Security group for ${each.value.instance_name}"
  vpc_id      = each.value.vpc_id

  dynamic "ingress" {
    for_each = each.value.security_group.ingress
    content {
      description = ingress.value.description
      from_port   = ingress.value.from_port
      to_port     = ingress.value.to_port
      protocol    = ingress.value.protocol
      cidr_blocks = ingress.value.cidr_blocks
      security_groups = ingress.value.security_groups
    }
  }

  dynamic "egress" {
    for_each = each.value.security_group.egress
    content {
      description = egress.value.description
      from_port   = egress.value.from_port
      to_port     = egress.value.to_port
      protocol    = egress.value.protocol
      cidr_blocks = egress.value.cidr_blocks
      security_groups = egress.value.security_groups
    }
  }

  tags = {
    Name        = "${each.value.instance_name}-sg"
    Environment = var.environment
  }
}

resource "aws_instance" "this" {
  for_each = var.instances

  ami                    = each.value.ami_id # pinned, literal, zero drift
  instance_type          = each.value.instance_type
  subnet_id              = each.value.subnet_id
  vpc_security_group_ids = [aws_security_group.this[each.key].id]
  iam_instance_profile   = each.value.iam_instance_profile != null ? each.value.iam_instance_profile : var.iam_instance_profile_name
  disable_api_termination = each.value.disable_api_termination
  key_name               = each.value.key_name

  user_data = each.value.enable_user_data && each.value.user_data_script_name != null ? file("${var.base_dir}/userdata_script/${each.value.user_data_script_name}") : null

  root_block_device {
    volume_size = each.value.volume_size
    encrypted   = true
    kms_key_id  = var.kms_key_arn
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 enforced
    http_put_response_hop_limit = 2
  }

  dynamic "instance_market_options" {
    for_each = each.value.is_spot ? [1] : []
    content {
      market_type = "spot"
      spot_options {
        spot_instance_type = "one-time"
      }
    }
  }

  tags = merge(
    {
      "Managed By"  = "Terragrunt"
      Environment   = var.environment
      Name          = each.value.instance_name
    },
    each.value.tags
  )

}
