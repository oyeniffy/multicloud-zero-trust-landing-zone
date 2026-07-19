# ------------------------------------------------------------
# Transit Gateway — central hub for inter-VPC and (optionally)
# cross-cloud routing. Equivalent role to the Azure hub VNet:
# every private subnet's default route points here.
# ------------------------------------------------------------

resource "aws_ec2_transit_gateway" "landing_zone" {
  description                    = "Landing zone TGW - ${var.environment}"
  default_route_table_association = "enable"
  default_route_table_propagation  = "enable"
  auto_accept_shared_attachments   = "disable" # Zero Trust: no auto-accept of cross-account attachments

  tags = {
    Name = "tgw-landingzone-${var.environment}"
  }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "landing_zone" {
  subnet_ids         = aws_subnet.private[*].id
  transit_gateway_id = aws_ec2_transit_gateway.landing_zone.id
  vpc_id             = aws_vpc.landing_zone.id

  tags = {
    Name = "tgw-attach-landingzone-${var.environment}"
  }
}

# Placeholder for a future cross-cloud connection (Azure VPN Gateway
# <-> AWS Site-to-Site VPN or Direct Connect / ExpressRoute). Not
# deployed by default because it carries real hourly cost — documented
# here so the extension point is obvious to a reviewer.
#
# resource "aws_vpn_gateway" "cross_cloud" {
#   vpc_id = aws_vpc.landing_zone.id
#   tags   = { Name = "vgw-cross-cloud-${var.environment}" }
# }
