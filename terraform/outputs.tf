output "bookstack_fqdn" {
  value = module.compute.public_fqdn
}

output "db_host" {
  value = module.database.db_host
}

output "db_name" {
  value = module.database.db_name
}

output "db_username" {
  value = module.database.db_username
}

output "db_password" {
  value     = module.database.db_password
  sensitive = true
}
