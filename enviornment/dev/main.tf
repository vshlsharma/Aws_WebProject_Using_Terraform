module "network" {
  source         = "../../modules/network"
  name           = var.name
  vpc_cidr       = var.vpc_cidr
  subnet         = var.subnet
  nat_subnet_key = var.nat_subnet_key
}
module "security" {
  source = "../../modules/security"
  name   = var.name
  vpc_id = module.network.vpc_id
}
module "compute" {
  source = "../../modules/compute"

  name              = var.name
  subnet_id         = module.network.private_subnet_id["az_a"]
  security_group_id = module.security.app_security_group_id
  ami_id            = "ami-0fc046003f946a104"
  # Ensure outbound routing and security rules exist before bootstrapping.
  depends_on = [
    module.network,
    module.security
  ]
}
module "alb" {
  source = "../../modules/alb"

  name              = var.name
  vpc_id            = module.network.vpc_id
  public_subnet_id  = values(module.network.public_subnet_id)
  security_group_id = module.security.alb_security_group_id
  instance_id       = module.compute.instance_id

  depends_on = [
    module.network,
    module.security
  ]
}