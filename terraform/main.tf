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
}