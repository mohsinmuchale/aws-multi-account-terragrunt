resource "aws_elastic_beanstalk_application" "this" {
  name        = var.application_name
  description = "Elastic Beanstalk application managed by Terraform"

  tags = var.tags
}


# EBS DEFAULT ENCRYPTION (Standalone at root level)

resource "aws_ebs_default_kms_key" "eb_custom_key" {
  key_arn = var.kms_key_arn

  depends_on = [
    aws_kms_grant.autoscaling_ebs
  ]
}

resource "aws_ebs_encryption_by_default" "eb_encryption" {
  enabled = true

  # Ensure the default key is set before enabling encryption
  depends_on = [aws_ebs_default_kms_key.eb_custom_key]
}


# ELASTIC BEANSTALK ENVIRONMENT

resource "aws_elastic_beanstalk_environment" "this" {
  name        = var.environment_name
  application = aws_elastic_beanstalk_application.this.name

  solution_stack_name = var.platform
  tier                = "WebServer"

  wait_for_ready_timeout = "20m"

 
  # EC2 INSTANCE
 

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "InstanceType"
    value     = join(",", var.instance_types)
  }

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "IamInstanceProfile"
    value     = aws_iam_instance_profile.eb_ec2.name
  }

  # EC2 instances remain private.
  setting {
    namespace = "aws:ec2:vpc"
    name      = "AssociatePublicIpAddress"
    value     = "false"
  }

  # EC2 Security Group
  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "SecurityGroups"
    value     = aws_security_group.eb_ec2.id
  }

 
  # AUTO SCALING
 

  setting {
    namespace = "aws:autoscaling:asg"
    name      = "MinSize"
    value     = tostring(var.min_instances)
  }

  setting {
    namespace = "aws:autoscaling:asg"
    name      = "MaxSize"
    value     = tostring(var.max_instances)
  }

 
  # ELASTIC BEANSTALK SERVICE ROLE
 

  setting {
    namespace = "aws:elasticbeanstalk:environment"
    name      = "ServiceRole"
    value     = aws_iam_role.eb_service.arn
  }

 
  # LOAD BALANCER
 

  setting {
    namespace = "aws:elasticbeanstalk:environment"
    name      = "LoadBalancerType"
    value     = "application"
  }

  # ALB Security Group
  setting {
    namespace = "aws:elbv2:loadbalancer"
    name      = "SecurityGroups"
    value     = aws_security_group.eb_alb.id
  }

 
  # VPC
 

  setting {
    namespace = "aws:ec2:vpc"
    name      = "VPCId"
    value     = var.vpc_id
  }

  # EC2 private subnets
  setting {
    namespace = "aws:ec2:vpc"
    name      = "Subnets"
    value     = join(",", var.instance_subnets)
  }

  # ALB subnets
  setting {
    namespace = "aws:ec2:vpc"
    name      = "ELBSubnets"
    value     = join(",", var.load_balancer_subnets)
  }

  # internet-facing OR internal
  setting {
    namespace = "aws:ec2:vpc"
    name      = "ELBScheme"
    value     = var.load_balancer_scheme
  }

 
  # ROOT EBS
 

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "RootVolumeType"
    value     = "gp3"
  }

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "RootVolumeSize"
    value     = tostring(var.root_volume_size)
  }

  #setting {
   # namespace = "aws:autoscaling:launchconfiguration"
   # name      = "RootVolumeKMSKeyId"
   # value     = var.kms_key_arn
  #}

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "RootVolumeIOPS"
    value     = tostring(var.root_volume_iops)
  }

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "RootVolumeThroughput"
    value     = tostring(var.root_volume_throughput)
  }

 
  # HEALTH CHECK
 

  setting {
    namespace = "aws:elasticbeanstalk:environment:process:default"
    name      = "HealthCheckPath"
    value     = var.health_check_path
  }

  # SPOT INSTANCES
  setting {
    namespace = "aws:ec2:instances"
    name      = "EnableSpot"
    value     = tostring(var.enable_spot)
  }

  setting {
    namespace = "aws:ec2:instances"
    name      = "SpotFleetOnDemandBase"
    value     = "0"
  }

  setting {
    namespace = "aws:ec2:instances"
    name      = "SpotFleetOnDemandAboveBasePercentage"
    value     = "0"
  }

 
  # MANAGED PLATFORM UPDATES
 

  setting {
    namespace = "aws:elasticbeanstalk:managedactions"
    name      = "ManagedActionsEnabled"
    value     = tostring(var.managed_updates_enabled)
  }

  setting {
    namespace = "aws:elasticbeanstalk:managedactions"
    name      = "PreferredStartTime"
    value     = var.preferred_start_time
  }

  setting {
    namespace = "aws:elasticbeanstalk:managedactions:platformupdate"
    name      = "UpdateLevel"
    value     = var.update_level
  }

 
  # HTTPS LISTENER
 

  dynamic "setting" {
    for_each = var.certificate_arn != null ? [var.certificate_arn] : []

    content {
      namespace = "aws:elbv2:listener:443"
      name      = "ListenerEnabled"
      value     = "true"
    }
  }

  dynamic "setting" {
    for_each = var.certificate_arn != null ? [var.certificate_arn] : []

    content {
      namespace = "aws:elbv2:listener:443"
      name      = "SSLCertificateArns"
      value     = setting.value
    }
  }

  dynamic "setting" {
    for_each = var.certificate_arn != null ? [var.certificate_arn] : []

    content {
      namespace = "aws:elbv2:listener:443"
      name      = "Protocol"
      value     = "HTTPS"
    }
  }

  # Route HTTPS Traffic to the default EC2 target process
  setting {
    namespace = "aws:elbv2:listener:443"
    name      = "DefaultProcess"
    value     = "default"
  }

  # Optional: Enable HTTP (80) to HTTPS (443) redirect at ALB level
  setting {
    namespace = "aws:elbv2:listener:80"
    name      = "ListenerEnabled"
    value     = "false"
  }

 
  # ENVIRONMENT VARIABLES
 

  dynamic "setting" {
    for_each = var.environment_variables

    content {
      namespace = "aws:elasticbeanstalk:application:environment"
      name      = setting.key
      value     = setting.value
    }
  }
  dynamic "setting" {
    for_each = var.option_settings

    content {
      namespace = setting.value.namespace
      name      = setting.value.name
      value     = setting.value.value
    }
  }

 
  # TAGS & DEPENDENCIES
 
  tags = var.tags

  depends_on = [
    aws_iam_role_policy_attachment.eb_service,
    aws_iam_role_policy_attachment.eb_ec2_web_tier,
    aws_iam_role_policy_attachment.eb_ec2_worker_tier,
    aws_iam_instance_profile.eb_ec2,
    aws_kms_grant.autoscaling_ebs,
    aws_ebs_default_kms_key.eb_custom_key,
    aws_ebs_encryption_by_default.eb_encryption
  ]
}


