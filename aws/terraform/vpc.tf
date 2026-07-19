# ------------------------------------------------------------
# Landing Zone VPC — segmented into public (TGW/NAT), private
# (workload), and no direct internet route for private subnets;
# all egress forced through the Transit Gateway attachment point,
# mirroring the Azure hub-spoke "everything through one choke
# point" pattern.
# ------------------------------------------------------------

resource "aws_vpc" "landing_zone" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "vpc-landingzone-${var.environment}"
  }
}

resource "aws_subnet" "public" {
  count                   = length(var.azs)
  vpc_id                  = aws_vpc.landing_zone.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = false # Zero Trust: no implicit public IPs, even in "public" subnet

  tags = {
    Name = "subnet-public-${var.environment}-${var.azs[count.index]}"
    Tier = "public"
  }
}

resource "aws_subnet" "private" {
  count             = length(var.azs)
  vpc_id            = aws_vpc.landing_zone.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 10)
  availability_zone = var.azs[count.index]

  tags = {
    Name = "subnet-private-workload-${var.environment}-${var.azs[count.index]}"
    Tier = "private"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.landing_zone.id

  tags = {
    Name = "igw-landingzone-${var.environment}"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.landing_zone.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "rt-public-${var.environment}"
  }
}

resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Private subnets route default traffic to the Transit Gateway,
# which is where centralised inspection/logging attaches — see
# transit-gateway.tf. This is the AWS-side equivalent of the
# Azure spoke's forced-tunnel-through-firewall UDR.
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.landing_zone.id

  route {
    cidr_block         = "0.0.0.0/0"
    transit_gateway_id = aws_ec2_transit_gateway.landing_zone.id
  }

  tags = {
    Name = "rt-private-${var.environment}"
  }

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.landing_zone]
}

resource "aws_route_table_association" "private" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

resource "aws_security_group" "workload_default_deny" {
  name        = "sg-workload-default-deny-${var.environment}"
  description = "Deny-by-default security group; explicit allow rules only"
  vpc_id      = aws_vpc.landing_zone.id

  # No ingress rules defined = deny all inbound by default (AWS SG default)

  egress {
    description = "Allow outbound only to the TGW-routed private CIDR range"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = {
    Name = "sg-workload-default-deny-${var.environment}"
  }
}
