# ---------------------------------------------------------
# ALB SECURITY GROUP
# ---------------------------------------------------------

resource "aws_security_group" "eb_alb" {
  name        = "${var.application_name}-alb-sg"
  description = "Security group for Elastic Beanstalk Application Load Balancer"
  vpc_id      = var.vpc_id

  tags = merge(
    var.tags,
    {
      Name = "${var.application_name}-alb-sg"
    }
  )
}

# ALB ingress
resource "aws_vpc_security_group_ingress_rule" "eb_alb_ingress" {
  for_each = { for port in var.alb_ports : tostring(port) => port }

  security_group_id = aws_security_group.eb_alb.id

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = each.value
  to_port     = each.value
  ip_protocol = "tcp"

  description = "Allow TCP ${each.value} to ALB"
}

# ALB egress
resource "aws_vpc_security_group_egress_rule" "eb_alb_egress" {
  security_group_id = aws_security_group.eb_alb.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"

  description = "Allow all outbound traffic from ALB"
}


# ---------------------------------------------------------
# EC2 SECURITY GROUP
# ---------------------------------------------------------

resource "aws_security_group" "eb_ec2" {
  name        = "${var.application_name}-ec2-sg"
  description = "Security group for Elastic Beanstalk EC2 instances"
  vpc_id      = var.vpc_id

  tags = merge(
    var.tags,
    {
      Name = "${var.application_name}-ec2-sg"
    }
  )
}

# EC2 application ports ONLY from ALB
resource "aws_vpc_security_group_ingress_rule" "eb_ec2_from_alb" {
  for_each = { for port in var.ec2_application_ports : tostring(port) => port }

  security_group_id = aws_security_group.eb_ec2.id

  referenced_security_group_id = aws_security_group.eb_alb.id

  from_port   = each.value
  to_port     = each.value
  ip_protocol = "tcp"

  description = "Allow application port ${each.value} from ALB"
}

# EC2 egress
resource "aws_vpc_security_group_egress_rule" "eb_ec2_egress" {
  security_group_id = aws_security_group.eb_ec2.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"

  description = "Allow all outbound traffic from EC2"
}

# Allow inbound MySQL traffic from the VPC CIDR directly to EC2
resource "aws_vpc_security_group_ingress_rule" "eb_ec2_mysql_vpc" {
  security_group_id = aws_security_group.eb_ec2.id

  cidr_ipv4         = var.vpc_cidr  # vpc_cidr was hardcoded here
  from_port   = 3306
  to_port     = 3306
  ip_protocol = "tcp"

  description = "Allow VPC internal traffic to EC2 on 3306"
}

# ---------------------------------------------------------
# RDS SECURITY GROUP
# ---------------------------------------------------------

resource "aws_security_group" "rds" {
  name        = "${var.application_name}-rds-sg"
  description = "Security group for RDS database"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.application_name}-rds-sg"
  })
}

# Inbound rule for VPC CIDRs
resource "aws_vpc_security_group_ingress_rule" "rds_from_cidrs" {
  for_each          = toset(var.allowed_cidr_blocks)
  security_group_id = aws_security_group.rds.id
  description       = "Allow MySQL access from allowed VPC CIDR"

  ip_protocol = "tcp"
  from_port   = var.database_port
  to_port     = var.database_port
  cidr_ipv4   = each.value
}

#  Inbound rule from EC2 Security Group directly
resource "aws_vpc_security_group_ingress_rule" "rds_from_ec2_sg" {
  count                        = var.ec2_security_group_id != null ? 1 : 0
  security_group_id            = aws_security_group.rds.id
  description                  = "Allow MySQL access from EC2 Security Group"

  ip_protocol                  = "tcp"
  from_port                    = var.database_port
  to_port                      = var.database_port
  referenced_security_group_id = var.ec2_security_group_id
}

# Allow Beanstalk EC2 instances to reach the external RDS database
resource "aws_security_group_rule" "eb_ec2_to_external_rds" {
  type                     = "ingress"
  from_port                = 3306
  to_port                  = 3306
  protocol                 = "tcp"

  # The exact ID of the actual RDS security group 
  security_group_id        = aws_security_group.rds.id

  # The Beanstalk EC2 security group managed by this module
  source_security_group_id = aws_security_group.eb_ec2.id

  description              = "Allow Beanstalk EC2 to reach Stage RDS"
}
