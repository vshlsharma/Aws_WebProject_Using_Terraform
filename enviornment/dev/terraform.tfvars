name     = "tf-web-dev"
vpc_cidr = "10.100.0.0/16"
subnet = {
  az_a = {
    availability_zone = "ap-south-1a"
    public_cidr       = "10.100.1.0/24"
    private_cidr      = "10.100.11.0/24"
  }

  az_b = {
    availability_zone = "ap-south-1b"
    public_cidr       = "10.100.2.0/24"
    private_cidr      = "10.100.12.0/24"
  }
}
nat_subnet_key = "az_a"