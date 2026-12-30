##-----------------------------------------------------------------------------
## Provider
##-----------------------------------------------------------------------------
provider "azurerm" {
  features {}
}

##-----------------------------------------------------------------------------
## Resource Group
##-----------------------------------------------------------------------------
module "resource_group" {
  source      = "terraform-az-modules/resource-group/azurerm"
  version     = "1.0.4"
  name        = "app"
  environment = "qa"
  label_order = ["name", "environment", "location"]
  location    = "canadacentral"
}

##-----------------------------------------------------------------------------
## Traffic Manager
##-----------------------------------------------------------------------------
module "traffic_manager" {
  source              = "../.."
  name                = "app"
  environment         = "qa"
  location            = module.resource_group.resource_group_location
  resource_group_name = module.resource_group.resource_group_name

  traffic_routing_method = "Priority"

  external_endpoints = {
    primary = {
      target   = "primary.example.com"
      priority = 1
    }
    secondary = {
      target   = "secondary.example.com"
      priority = 2
    }
  }
}
