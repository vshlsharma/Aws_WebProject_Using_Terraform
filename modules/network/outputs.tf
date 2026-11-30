output "vpc_id" {
  value = aws_vpc.main.id
}
output "public_subnet_id" {
  value = {
    for key, subnet in aws_subnet.public:
    key => subnet.id
  }
}
output "private_subnet_id" {
  value = {
    for key, subnet in aws_subnet.private:
    key => subnet.id
  }
}
output "nat_gateway_id" {
  value = aws_nat_gateway.main.id
}
output "private_default_route_id" {
  description = "Exposes the private egress route for later dependency wiring"
  value       = aws_route.private-routing.id
}