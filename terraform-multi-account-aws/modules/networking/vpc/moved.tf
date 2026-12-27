moved {
  from = aws_eip.nat
  to   = aws_eip.nat_eip
}

moved {
  from = aws_nat_gateway.nat
  to   = aws_nat_gateway.nat_gw
}

moved {
  from = aws_route.public_internet
  to   = aws_route.internet_access
}

moved {
  from = aws_security_group.vpc_endpoint
  to   = aws_security_group.vpc_endpoint_sg
}
