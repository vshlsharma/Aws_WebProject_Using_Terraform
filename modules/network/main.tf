# VPC Creation
resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support = true
  tags = {
    Name = "${var.name}-vpc"
  }
}
# internet gatewaty creation
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags = {
    Name = "${var.name}-igw"
  }
}
#Two Public subnet creation 
resource "aws_subnet" "public" {
  for_each = var.subnet
  vpc_id = aws_vpc.main.id
  availability_zone = each.value.availability_zone
  cidr_block = each.value.public_cidr
  map_public_ip_on_launch = false
  tags = {
    Name = "${var.name}-public-${each.key}"
    Tier = "Public"
  }
}

#Two private subnet creation
resource "aws_subnet" "private" {
  for_each = var.subnet
  vpc_id = aws_vpc.main.id
  availability_zone = each.value.availability_zone
  cidr_block = each.value.private_cidr
  map_public_ip_on_launch = false
  tags = {
    Name = "${var.name}-private-${each.key}"
    Tier = "Private"
  }
}

#Route table creation firstly public routing it will complete in three steps below -
# 1: public route table bnayege pehle
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  tags = {
    Name = "${var.name}-public-rt"
  }
}
# 2: add route in this public route table internet se trafic IGW per aayega public subnet me
resource "aws_route" "public-routing" {
  route_table_id = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id = aws_internet_gateway.main.id
}
# 3: assign this route table to public subnet 
resource "aws_route_table_association" "public" {
  for_each = var.subnet

  subnet_id = aws_subnet.public[each.key].id
  route_table_id = aws_route_table.public.id
}

# creation of private route table it wil complete in below three steps 
# 1: Pehle ek elastic IP bnanege 
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${var.name}-nat-eip"
  }
}
# 2: ek nat gateway bnayege and is eip ko usko assign kr denge
resource "aws_nat_gateway" "main" {
  subnet_id = aws_subnet.public[var.nat_subnet_key].id
  allocation_id = aws_eip.nat.id

  depends_on = [ 
    aws_route.public-routing ,
    aws_route_table_association.public
   ]
}
# 3: now will create private route table 
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id
  tags = {
    Name = "${var.name}-private-rt"
  }
}
# 4: add route rules for this private route table 
resource "aws_route" "private-routing" {
  route_table_id = aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id = aws_nat_gateway.main.id
}
# 5: now will assign this route table to our private subnet 
resource "aws_route_table_association" "private" {
  for_each = var.subnet

  subnet_id = aws_subnet.private[each.key].id
  route_table_id = aws_route_table.private.id
}
