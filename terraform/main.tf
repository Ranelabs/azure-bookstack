locals {
  location = "centralus"

  tags = {
    Environment = "dev"
    Project     = "bookstack"
    Owner       = "rane"
  }
}

resource "azurerm_resource_group" "main" {
  name     = "rg-bookstack"
  location = local.location
  tags     = local.tags
}

module "network" {
  source              = "./modules/network"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.location
  tags                = local.tags
  admin_ip_cidrs      = var.admin_ips
}

module "database" {
  source              = "./modules/database"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.location
  tags                = local.tags
  subnet_id           = module.network.db_subnet_id
  vnet_id             = module.network.vnet_id
}

module "compute" {
  source              = "./modules/compute"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.location
  tags                = local.tags
  subnet_id           = module.network.app_subnet_id
  ssh_public_key      = var.ssh_public_key
  vm_size             = "Standard_D2als_v6"
}
module "monitoring" {
  source              = "./modules/monitoring"
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
  alert_email         = var.alert_email
  vm_id               = module.compute.vm_id
  db_server_id        = module.database.server_id
}

module "backup" {
  source              = "./modules/backup"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.location
  tags                = local.tags
  vm_id               = module.compute.vm_id
}

module "keyvault" {
  source              = "./modules/keyvault"
  location            = local.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
  vm_principal_id     = module.compute.vm_principal_id
  db_password         = module.database.db_password
  deployer_object_id  = var.deployer_object_id
  ci_object_id        = var.ci_object_id
}
