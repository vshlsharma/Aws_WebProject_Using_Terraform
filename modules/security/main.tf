variable "name" {
  description = "Prefix for security group names"
  type        = string
}

variable "vpc_id" {
  description = "VPC where the security groups will be created"
  type        = string
}

# 2 security group bnayege ek for public load balancer ke liye or ek private ec2 instance ke liyee
resource "aws_security_group" "alb" {
  name_prefix = "${var.name}-alb-"
  description = "Public HTTP access to the ALB"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name}-alb-sg"
  }
}
resource "aws_security_group" "app" {
  name_prefix = "${var.name}-app-"
  description = "Application access from the ALB only"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name}-app-sg"
  }
}

# ab security group ke inbound(ingress) and outbound(eggress) rule add krege 

resource "aws_vpc_security_group_ingress_rule" "int_to_alb" {
  security_group_id = aws_security_group.alb.id
  description       = "Public HTTP for the learning application"
  cidr_ipv4 = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port = "80"
  to_port = "80"
}
resource "aws_vpc_security_group_egress_rule" "alb_to_app" {
  security_group_id = aws_security_group.alb.id
  referenced_security_group_id = aws_security_group.app.id
  description                  = "HTTP requests and health checks to app"
  ip_protocol = "tcp"
  from_port = "80"
  to_port = "80"
}
resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  security_group_id            = aws_security_group.app.id
  referenced_security_group_id = aws_security_group.alb.id
  description                  = "HTTP from ALB only"

  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
}
resource "aws_vpc_security_group_egress_rule" "app_outbound" {
  security_group_id = aws_security_group.app.id
  description       = "Outbound access for the learning application"

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}

output "alb_security_group_id" {
  value = aws_security_group.alb.id
}
output "app_security_group_id" {
  value = aws_security_group.app.id
}