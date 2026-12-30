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
## Child profile: weighted split inside one region
##-----------------------------------------------------------------------------
module "child" {
  source              = "../.."
  name                = "app-child"
  environment         = "qa"
  location            = module.resource_group.resource_group_location
  resource_group_name = module.resource_group.resource_group_name

  traffic_routing_method = "Weighted"

  external_endpoints = {
    blue  = { target = "blue.example.com", weight = 90 }
    green = { target = "green.example.com", weight = 10 }
  }
}

##-----------------------------------------------------------------------------
## Parent profile: sends each user to the closest region
##-----------------------------------------------------------------------------
module "parent" {
  source              = "../.."
  name                = "app-parent"
  environment         = "qa"
  location            = module.resource_group.resource_group_location
  resource_group_name = module.resource_group.resource_group_name

  traffic_routing_method = "Performance"

  nested_endpoints = {
    canada = {
      target_resource_id      = module.child.resource_id
      endpoint_location       = "canadacentral"
      minimum_child_endpoints = 1
    }
  }

  external_endpoints = {
    europe = {
      target            = "eu.example.com"
      endpoint_location = "westeurope"
    }
  }
}
