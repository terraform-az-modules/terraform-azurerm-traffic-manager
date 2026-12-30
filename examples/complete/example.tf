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
## Log Analytics
##-----------------------------------------------------------------------------
module "log_analytics" {
  source              = "terraform-az-modules/log-analytics/azurerm"
  version             = "2.1.1"
  name                = "app"
  environment         = "qa"
  location            = module.resource_group.resource_group_location
  resource_group_name = module.resource_group.resource_group_name
}

##-----------------------------------------------------------------------------
## Public IP used as an Azure endpoint (a DNS label is required)
##-----------------------------------------------------------------------------
resource "azurerm_public_ip" "main" {
  name                = "pip-app-qa-cace"
  resource_group_name = module.resource_group.resource_group_name
  location            = module.resource_group.resource_group_location
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = "app-qa-traffic-manager"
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

  traffic_routing_method = "Weighted"
  traffic_view_enabled   = true
  dns_relative_name      = "app-qa-weighted"
  dns_ttl                = 30

  monitor_config = {
    protocol                     = "HTTPS"
    port                         = 443
    path                         = "/healthz"
    expected_status_code_ranges  = ["200-299"]
    interval_in_seconds          = 10
    timeout_in_seconds           = 5
    tolerated_number_of_failures = 2
  }

  azure_endpoints = {
    canadacentral = {
      target_resource_id = azurerm_public_ip.main.id
      weight             = 90
    }
  }

  external_endpoints = {
    on_premises = {
      name           = "on-premises"
      target         = "onprem.example.com"
      weight         = 10
      custom_headers = { host = "app.example.com" }
    }
  }

  diagnostic_settings = {
    law = {
      workspace_resource_id = module.log_analytics.workspace_id
    }
  }

  extra_tags = {
    owner = "platform"
  }
}
