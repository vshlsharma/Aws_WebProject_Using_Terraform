variable "name" {
  description = "Prefix for netwrok rsource name"
  type = string
}
variable "vpc_cidr" {
  type = string
}
variable "subnet" {
  type = map(object({
    availability_zone = string
    public_cidr       = string
    private_cidr      = string
  }))
}
variable "nat_subnet_key" {
  type = string
}