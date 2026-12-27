# ---------------------------------------------------------
# REGION-LEVEL EBS ENCRYPTION (Runs only once)
# ---------------------------------------------------------
resource "aws_ebs_default_kms_key" "eb_custom_key" {
  key_arn = var.kms_key_arn
}

resource "aws_ebs_encryption_by_default" "eb_encryption" {
  enabled    = true
  depends_on = [aws_ebs_default_kms_key.eb_custom_key]
}

# ---------------------------------------------------------
# BEANSTALK ENVIRONMENTS LOOP
# ---------------------------------------------------------
module "beanstalk_apps" {
  source   = "../beanstalk" 
  for_each = var.environments

  # Unique inputs per environment
  application_name      = each.value.application_name
  environment_name      = each.value.environment_name
  load_balancer_scheme  = each.value.load_balancer_scheme
  load_balancer_subnets = each.value.load_balancer_subnets
  deployment_bucket_name = each.value.deployment_bucket_name
  tekton_role_name       = each.value.tekton_role_name
  option_settings = try(each.value.option_settings, [])

  # Merge global and specific overrides
  environment_variables = merge(var.environment_variables, each.value.environment_variables)
  tags                  = merge(var.tags, each.value.tags)

  # Overrides (use specific if provided, else shared)
  instance_types = coalesce(each.value.instance_types, var.instance_types)
  min_instances  = coalesce(each.value.min_instances, var.min_instances)
  max_instances  = coalesce(each.value.max_instances, var.max_instances)

  # Shared inputs passed directly down
  enable_spot             = var.enable_spot
  platform                = var.platform
  vpc_id                  = var.vpc_id
  instance_subnets        = each.value.instance_subnets
  vpc_cidr                = var.vpc_cidr
  certificate_arn         = var.certificate_arn
  root_volume_size        = var.root_volume_size
  root_volume_iops        = var.root_volume_iops
  root_volume_throughput  = var.root_volume_throughput
  kms_key_arn             = var.kms_key_arn
  autoscaling_role_arn    = var.autoscaling_role_arn
  health_check_path       = coalesce(each.value.health_check_path, var.health_check_path)
  managed_updates_enabled = var.managed_updates_enabled
  update_level            = var.update_level
  preferred_start_time    = var.preferred_start_time
  alb_ports               = var.alb_ports
  ec2_application_ports   = var.ec2_application_ports
  
  depends_on = [aws_ebs_encryption_by_default.eb_encryption]
}

