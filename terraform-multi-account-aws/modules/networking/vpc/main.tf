data "aws_region" "current" {}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  selected_azs = slice(
    data.aws_availability_zones.available.names,
    0,
    var.az_count
  )

  common_tags = merge(
    var.tags
  )

  nat_gw_count        = var.nat_gateway_count
  private_rt_count    = length(var.private_app_subnet_cidrs) > 0 ? var.nat_gateway_count : 0
  private_db_rt_count = length(var.private_db_subnet_cidrs) > 0 ? var.nat_gateway_count : 0
}

# =========================================================
# VPC
# =========================================================

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(
    local.common_tags,
    {
      Name = "${var.vpc_name}-vpc"
    }
  )
}

# =========================================================
# Internet Gateway
# =========================================================

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = merge(
    local.common_tags,
    {
      Name = "${var.vpc_name}-igw"
    }
  )
}

# =========================================================
# Public Subnets
# =========================================================

resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id = aws_vpc.main.id

  cidr_block = var.public_subnet_cidrs[count.index]

  availability_zone = local.selected_azs[
    count.index % length(local.selected_azs)
  ]

  map_public_ip_on_launch = true

  tags = merge(
    local.common_tags,
    {
      Name = "${var.subnet_prefix}-public-${count.index + 1}"
    }
  )
}

# =========================================================
# Private Application Subnets
# =========================================================

resource "aws_subnet" "private_app" {
  count = length(var.private_app_subnet_cidrs)

  vpc_id = aws_vpc.main.id

  cidr_block = var.private_app_subnet_cidrs[count.index]

  availability_zone = local.selected_azs[
    count.index % length(local.selected_azs)
  ]

  tags = merge(
    local.common_tags,
    {
      Name = "${var.subnet_prefix}-private-app-${count.index + 1}"
    }
  )
}

# =========================================================
# Private Database Subnets
# =========================================================

resource "aws_subnet" "private_db" {
  count = length(var.private_db_subnet_cidrs)

  vpc_id = aws_vpc.main.id

  cidr_block = var.private_db_subnet_cidrs[count.index]

  availability_zone = local.selected_azs[
    count.index % length(local.selected_azs)
  ]

  tags = merge(
    local.common_tags,
    {
      Name = "${var.subnet_prefix}-private-db-${count.index + 1}"
    }
  )
}

# =========================================================
# Elastic IP 
# =========================================================
resource "aws_eip" "nat_eip" {
  count = local.nat_gw_count

  domain = "vpc"

  tags = merge(
    local.common_tags,
    {
      Name = var.nat_gateway_count == 1 ? "${var.vpc_name}-nat-eip" : "${var.vpc_name}-nat-eip-${count.index + 1}"
    }
  )
}

# =========================================================
# NAT Gateway 
# =========================================================
resource "aws_nat_gateway" "nat_gw" {
  count = local.nat_gw_count

  allocation_id = aws_eip.nat_eip[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = merge(
    local.common_tags,
    {
      Name = var.nat_gateway_count == 1 ? "${var.vpc_name}-nat" : "${var.vpc_name}-nat-${count.index + 1}"
    }
  )

  lifecycle {
    precondition {
      condition     = var.nat_gateway_count >= 1 && var.nat_gateway_count <= min(var.az_count, length(var.public_subnet_cidrs))
      error_message = "nat_gateway_count 1 se lekar min(az_count, public subnets length) ke beech hona chahiye."
    }
  }

  depends_on = [
    aws_internet_gateway.igw
  ]
}

# =========================================================
# Public Route Table
# =========================================================

resource "aws_route_table" "public" {
  count = length(var.public_subnet_cidrs) > 0 ? 1 : 0

  vpc_id = aws_vpc.main.id

  tags = merge(
    local.common_tags,
    {
      Name = "${var.subnet_prefix}-public-rt"
    }
  )
}

# =========================================================
# Public Internet Route
# =========================================================

resource "aws_route" "internet_access" {
  count = length(var.public_subnet_cidrs) > 0 ? 1 : 0

  route_table_id = aws_route_table.public[0].id

  destination_cidr_block = "0.0.0.0/0"

  gateway_id = aws_internet_gateway.igw.id
}

# =========================================================
# Public Route Table Associations
# =========================================================

resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_cidrs)

  subnet_id = aws_subnet.public[count.index].id

  route_table_id = aws_route_table.public[0].id
}

# =========================================================
# Private App Route Table (1 per AZ for Prod, 1 total for Stage)
# =========================================================
resource "aws_route_table" "private_app" {
  count = local.private_rt_count

  vpc_id = aws_vpc.main.id

  tags = merge(
    local.common_tags,
    {
      # Appends the actual AZ name to the route table in Prod so you know exactly which is which
      Name = var.nat_gateway_count == 1 ? "${var.subnet_prefix}-private-app-rt" : "${var.subnet_prefix}-private-app-rt-${local.selected_azs[count.index]}"
    }
  )
}

# =========================================================
# Private App -> NAT Gateway Route (Strict AZ Alignment)
# =========================================================
resource "aws_route" "private_app_nat" {
  count = length(var.private_app_subnet_cidrs) > 0 ? local.private_rt_count : 0

  route_table_id         = aws_route_table.private_app[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  
  # Maps Route Table AZ strictly to NAT Gateway AZ
  nat_gateway_id         = aws_nat_gateway.nat_gw[count.index].id
}

# =========================================================
# Private App Route Table Associations
# =========================================================
resource "aws_route_table_association" "private_app" {
  count = length(var.private_app_subnet_cidrs)

  subnet_id = aws_subnet.private_app[count.index].id
  
  # Uses modulo math to ensure Subnet[X] gets attached to the Route Table in its exact same AZ
  route_table_id = aws_route_table.private_app[min(count.index % length(local.selected_azs), local.nat_gw_count - 1)].id
}

# =========================================================
# Private DB Route Table (1 per AZ for Prod, 1 total for Stage)
# =========================================================
resource "aws_route_table" "private_db" {
  count = local.private_db_rt_count

  vpc_id = aws_vpc.main.id

  tags = merge(
    local.common_tags,
    {
      # Appends the actual AZ name to the route table in Prod
      Name = var.nat_gateway_count == 1 ? "${var.subnet_prefix}-private-db-rt" : "${var.subnet_prefix}-private-db-rt-${local.selected_azs[count.index]}"
    }
  )
}

# =========================================================
# Private DB -> Internet Gateway Route (Conditional)
# =========================================================
resource "aws_route" "private_db_igw" {
  # Only creates the route if ig_for_db_subnet is TRUE
  count = var.ig_for_db_subnet && length(var.private_db_subnet_cidrs) > 0 ? local.private_db_rt_count : 0

  route_table_id         = aws_route_table.private_db[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  
  gateway_id = aws_internet_gateway.igw.id
}

# =========================================================
# Private DB Route Table Associations (Strict AZ Alignment)
# =========================================================
resource "aws_route_table_association" "private_db" {
  count = length(var.private_db_subnet_cidrs)

  subnet_id = aws_subnet.private_db[count.index].id

  # Uses modulo math to ensure DB Subnet[X] gets attached to the DB Route Table in its exact same AZ
  route_table_id = aws_route_table.private_db[min(count.index % length(local.selected_azs), local.nat_gw_count - 1)].id
}


# =========================================================
# VPC Endpoint Security Group
# =========================================================

resource "aws_security_group" "vpc_endpoint_sg" {
  count = (var.enable_ssm_core_endpoints || var.enable_ecr_pull_endpoints || var.enable_logs_endpoint || var.enable_kms_endpoint || var.enable_secretsmanager_endpoint) ? 1 : 0
  name = "${var.subnet_prefix}-vpc-endpoint-sg"
  description = "Security group for VPC interface endpoints"

  vpc_id = aws_vpc.main.id

  ingress {
    description = "Allow HTTPS from VPC"

    from_port = 443
    to_port   = 443

    protocol = "tcp"

    cidr_blocks = [
      var.vpc_cidr
    ]
  }

  egress {
    description = "Allow HTTPS to VPC"

    from_port = 443
    to_port   = 443

    protocol = "tcp"

    cidr_blocks = [
      var.vpc_cidr
    ]
  }
  lifecycle {
    create_before_destroy = true
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${var.subnet_prefix}-vpc-endpoint-sg"
    }
  )
}

# =========================================================
# S3 Gateway Endpoint
# =========================================================
resource "aws_vpc_endpoint" "s3" {
  count = var.enable_s3_endpoint ? 1 : 0

  vpc_id = aws_vpc.main.id
  service_name = "com.amazonaws.${data.aws_region.current.name}.s3"
  vpc_endpoint_type = "Gateway"

  # Use splat operator [*] to grab all route table IDs safely
  route_table_ids = compact(concat(
    aws_route_table.private_app[*].id,
    aws_route_table.private_db[*].id
  ))

  tags = merge(
    local.common_tags,
    {
      Name = "${var.subnet_prefix}-s3-endpoint"
    }
  )
}

# =========================================================
# SSM Interface Endpoint
# =========================================================

resource "aws_vpc_endpoint" "ssm" {
  count = var.enable_ssm_core_endpoints ? 1 : 0

  vpc_id = aws_vpc.main.id

  service_name = "com.amazonaws.${data.aws_region.current.name}.ssm"

  vpc_endpoint_type = "Interface"

  subnet_ids = var.endpoint_subnet_type == "private_app" ? (
    slice(aws_subnet.private_app[*].id, 0, min(length(var.private_app_subnet_cidrs), var.az_count))
  ) : (
    slice(aws_subnet.private_db[*].id, 0, min(length(var.private_db_subnet_cidrs), var.az_count))
  )

  security_group_ids = [aws_security_group.vpc_endpoint_sg[0].id]

  private_dns_enabled = true

  tags = merge(
    local.common_tags,
    {
      Name = "${var.subnet_prefix}-ssm-endpoint"
    }
  )
}

# =========================================================
# ECR API Interface Endpoint
# =========================================================

resource "aws_vpc_endpoint" "ecr_api" {
  count = var.enable_ecr_pull_endpoints ? 1 : 0

  vpc_id = aws_vpc.main.id

  service_name = "com.amazonaws.${data.aws_region.current.name}.ecr.api"

  vpc_endpoint_type = "Interface"

  subnet_ids = var.endpoint_subnet_type == "private_app" ? (
    slice(aws_subnet.private_app[*].id, 0, min(length(var.private_app_subnet_cidrs), var.az_count))
  ) : (
    slice(aws_subnet.private_db[*].id, 0, min(length(var.private_db_subnet_cidrs), var.az_count))
  )

  security_group_ids = [aws_security_group.vpc_endpoint_sg[0].id]

  private_dns_enabled = true

  tags = merge(
    local.common_tags,
    {
      Name = "${var.subnet_prefix}-ecr-api"
    }
  )
}


# =========================================================
# DynamoDB Gateway Endpoint
# =========================================================
resource "aws_vpc_endpoint" "dynamodb" {
  count             = var.enable_dynamodb_endpoint ? 1 : 0
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${data.aws_region.current.name}.dynamodb"
  vpc_endpoint_type = "Gateway"

  route_table_ids = compact(concat(
    aws_route_table.private_app[*].id,
    aws_route_table.private_db[*].id
  ))

  tags = merge(local.common_tags, { Name = "${var.subnet_prefix}-dynamodb-endpoint" })
}

# =========================================================
# Additional Interface Endpoints (SSM, EC2, ECR DKR, Logs, KMS, SecretsManager)
# =========================================================

resource "aws_vpc_endpoint" "ssmmessages" {
  count               = var.enable_ssm_core_endpoints ? 1 : 0
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.ssmmessages"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  security_group_ids = [aws_security_group.vpc_endpoint_sg[0].id]
  subnet_ids = var.endpoint_subnet_type == "private_app" ? (
    slice(aws_subnet.private_app[*].id, 0, min(length(var.private_app_subnet_cidrs), var.az_count))
  ) : (
    slice(aws_subnet.private_db[*].id, 0, min(length(var.private_db_subnet_cidrs), var.az_count))
  )
  tags = merge(local.common_tags, { Name = "${var.subnet_prefix}-ssmmessages-endpoint" })
}

resource "aws_vpc_endpoint" "ec2messages" {
  count               = var.enable_ssm_core_endpoints ? 1 : 0
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.ec2messages"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  security_group_ids = [aws_security_group.vpc_endpoint_sg[0].id]
  subnet_ids = var.endpoint_subnet_type == "private_app" ? (
    slice(aws_subnet.private_app[*].id, 0, min(length(var.private_app_subnet_cidrs), var.az_count))
  ) : (
    slice(aws_subnet.private_db[*].id, 0, min(length(var.private_db_subnet_cidrs), var.az_count))
  )
  tags = merge(local.common_tags, { Name = "${var.subnet_prefix}-ec2messages-endpoint" })
}

resource "aws_vpc_endpoint" "ecr_dkr" {
  count               = var.enable_ecr_pull_endpoints ? 1 : 0
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.ecr.dkr"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  security_group_ids = [aws_security_group.vpc_endpoint_sg[0].id]
  subnet_ids = var.endpoint_subnet_type == "private_app" ? (
    slice(aws_subnet.private_app[*].id, 0, min(length(var.private_app_subnet_cidrs), var.az_count))
  ) : (
    slice(aws_subnet.private_db[*].id, 0, min(length(var.private_db_subnet_cidrs), var.az_count))
  )
  tags = merge(local.common_tags, { Name = "${var.subnet_prefix}-ecr-dkr-endpoint" })
}

resource "aws_vpc_endpoint" "logs" {
  count               = var.enable_logs_endpoint ? 1 : 0
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.logs"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  security_group_ids = [aws_security_group.vpc_endpoint_sg[0].id]
  subnet_ids = var.endpoint_subnet_type == "private_app" ? (
    slice(aws_subnet.private_app[*].id, 0, min(length(var.private_app_subnet_cidrs), var.az_count))
  ) : (
    slice(aws_subnet.private_db[*].id, 0, min(length(var.private_db_subnet_cidrs), var.az_count))
  )
  tags = merge(local.common_tags, { Name = "${var.subnet_prefix}-logs-endpoint" })
}

resource "aws_vpc_endpoint" "kms" {
  count               = var.enable_kms_endpoint ? 1 : 0
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.kms"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  security_group_ids = [aws_security_group.vpc_endpoint_sg[0].id]
  subnet_ids = var.endpoint_subnet_type == "private_app" ? (
    slice(aws_subnet.private_app[*].id, 0, min(length(var.private_app_subnet_cidrs), var.az_count))
  ) : (
    slice(aws_subnet.private_db[*].id, 0, min(length(var.private_db_subnet_cidrs), var.az_count))
  )
  tags = merge(local.common_tags, { Name = "${var.subnet_prefix}-kms-endpoint" })
}

resource "aws_vpc_endpoint" "secretsmanager" {
  count               = var.enable_secretsmanager_endpoint ? 1 : 0
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  security_group_ids = [aws_security_group.vpc_endpoint_sg[0].id]
  subnet_ids = var.endpoint_subnet_type == "private_app" ? (
    slice(aws_subnet.private_app[*].id, 0, min(length(var.private_app_subnet_cidrs), var.az_count))
  ) : (
    slice(aws_subnet.private_db[*].id, 0, min(length(var.private_db_subnet_cidrs), var.az_count))
  )
  tags = merge(local.common_tags, { Name = "${var.subnet_prefix}-secretsmanager-endpoint" })
}
