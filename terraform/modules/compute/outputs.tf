output "public_fqdn" {
  value = azurerm_public_ip.this.fqdn
}

output "public_ip" {
  value = azurerm_public_ip.this.ip_address
}

output "vm_principal_id" {
  value = azurerm_linux_virtual_machine.this.identity[0].principal_id
}

output "vm_id" {
  value = azurerm_linux_virtual_machine.this.id
}
