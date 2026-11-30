output "vpc_id" {
  value = module.network.vpc_id
}

output "public_subnet_ids" {
  value = module.network.public_subnet_id
}

output "private_subnet_ids" {
  value = module.network.private_subnet_id
}
output "app_instance_id" {
  value = module.compute.instance_id
}

output "app_private_ip" {
  value = module.compute.private_ip
}
output "website_url" {
  value = "http://${module.alb.dns_name}"
}