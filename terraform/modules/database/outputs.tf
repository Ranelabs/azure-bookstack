output "db_host" {
  value = azurerm_mysql_flexible_server.this.fqdn
}

output "db_name" {
  value = azurerm_mysql_flexible_database.bookstack.name
}

output "db_username" {
  value = azurerm_mysql_flexible_server.this.administrator_login
}

output "db_password" {
  value     = random_password.db.result
  sensitive = true
}
output "server_id" {
  value = azurerm_mysql_flexible_server.this.id
}
