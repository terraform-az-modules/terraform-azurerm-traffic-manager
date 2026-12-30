# Tests with a mocked azurerm provider: no Azure credentials needed.
mock_provider "azurerm" {
  mock_resource "azurerm_traffic_manager_profile" {
    defaults = {
      id   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/trafficManagerProfiles/traf-test"
      fqdn = "traf-test.trafficmanager.net"
    }
  }
}

variables {
  name                = "app"
  environment         = "test"
  location            = "canadacentral"
  resource_group_name = "rg-test"
}

run "defaults" {
  command = apply

  assert {
    condition     = azurerm_traffic_manager_profile.main[0].name == "traf-app-test-cace" && azurerm_traffic_manager_profile.main[0].dns_config[0].relative_name == "traf-app-test-cace"
    error_message = "Profile and DNS names must come from the labels."
  }

  assert {
    condition     = azurerm_traffic_manager_profile.main[0].monitor_config[0].protocol == "HTTPS" && azurerm_traffic_manager_profile.main[0].monitor_config[0].port == 443 && azurerm_traffic_manager_profile.main[0].monitor_config[0].path == "/" && azurerm_traffic_manager_profile.main[0].monitor_config[0].timeout_in_seconds == 10
    error_message = "Health probes must default to HTTPS on port 443."
  }

  assert {
    condition     = output.fqdn == "traf-test.trafficmanager.net" && output.resource_id != null
    error_message = "Outputs must expose the profile."
  }

  assert {
    condition     = length(azurerm_management_lock.main) == 0
    error_message = "No lock must be created by default."
  }
}

run "disabled" {
  command = plan

  variables {
    enabled             = false
    lock                = { kind = "CanNotDelete" }
    external_endpoints  = { a = { target = "a.example.com", endpoint_location = "westeurope" } }
    diagnostic_settings = { law = { storage_account_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Storage/storageAccounts/sttest" } }
  }

  assert {
    condition     = length(azurerm_traffic_manager_profile.main) == 0 && length(azurerm_traffic_manager_external_endpoint.main) == 0 && length(azurerm_monitor_diagnostic_setting.main) == 0 && length(azurerm_management_lock.main) == 0
    error_message = "enabled = false must create nothing."
  }

  assert {
    condition     = output.resource_id == null && output.fqdn == null && length(output.external_endpoint_ids) == 0
    error_message = "Outputs must survive enabled = false."
  }
}

run "suffix_and_custom_name" {
  command = plan

  variables {
    custom_name              = "edge"
    resource_position_prefix = false
    dns_relative_name        = "my-edge"
  }

  assert {
    condition     = azurerm_traffic_manager_profile.main[0].name == "edge-traf" && azurerm_traffic_manager_profile.main[0].dns_config[0].relative_name == "my-edge"
    error_message = "custom_name, suffix position and dns_relative_name must be honoured."
  }
}

run "all_endpoint_types" {
  command = apply

  variables {
    traffic_routing_method = "Priority"
    azure_endpoints = {
      app = {
        target_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/pip-test"
        priority           = 1
      }
    }
    external_endpoints = {
      dr = {
        name           = "dr-site"
        target         = "dr.example.com"
        priority       = 2
        custom_headers = { host = "app.example.com" }
      }
    }
    nested_endpoints = {
      child = {
        target_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/trafficManagerProfiles/child"
        priority           = 3
      }
    }
    diagnostic_settings = {
      sa = { storage_account_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Storage/storageAccounts/sttest" }
    }
  }

  assert {
    condition     = azurerm_traffic_manager_azure_endpoint.main["app"].name == "app" && azurerm_traffic_manager_external_endpoint.main["dr"].name == "dr-site" && azurerm_traffic_manager_nested_endpoint.main["child"].minimum_child_endpoints == 1
    error_message = "Endpoint names must default to the map key, and minimum_child_endpoints to 1."
  }

  assert {
    condition     = one(azurerm_monitor_diagnostic_setting.main["sa"].enabled_log).category == "ProbeHealthStatusEvents" && length(azurerm_monitor_diagnostic_setting.main["sa"].enabled_metric) == 1
    error_message = "Diagnostic settings must send probe health logs and all metrics by default."
  }
}

run "tcp_probe_has_no_path" {
  command = plan

  variables {
    monitor_config = { protocol = "TCP", port = 5432, interval_in_seconds = 10 }
  }

  assert {
    condition     = azurerm_traffic_manager_profile.main[0].monitor_config[0].path == null && azurerm_traffic_manager_profile.main[0].monitor_config[0].timeout_in_seconds == 9
    error_message = "A TCP probe must have no path, and fast probing must default to a 9 second timeout."
  }
}

run "multivalue" {
  command = plan

  variables {
    traffic_routing_method = "MultiValue"
    max_return             = 2
    external_endpoints     = { a = { target = "192.0.2.10" }, b = { target = "192.0.2.11" } }
  }

  assert {
    condition     = azurerm_traffic_manager_profile.main[0].max_return == 2
    error_message = "max_return must be passed to the profile."
  }
}

run "subnet_routing" {
  command = plan

  variables {
    traffic_routing_method = "Subnet"
    external_endpoints = {
      office   = { target = "office.example.com", subnets = [{ first = "192.0.2.0", scope = 24 }] }
      fallback = { target = "www.example.com" }
    }
  }

  assert {
    condition     = length(azurerm_traffic_manager_external_endpoint.main["office"].subnet) == 1
    error_message = "Subnets must be passed to the endpoint."
  }
}

run "rejects_multivalue_without_max_return" {
  command = plan
  variables { traffic_routing_method = "MultiValue" }
  expect_failures = [var.max_return]
}

run "rejects_unknown_routing_method" {
  command = plan
  variables { traffic_routing_method = "RoundRobin" }
  expect_failures = [var.traffic_routing_method]
}

run "rejects_tcp_with_path" {
  command = plan
  variables { monitor_config = { protocol = "TCP", port = 80, path = "/" } }
  expect_failures = [var.monitor_config]
}

run "rejects_timeout_over_fast_probe_limit" {
  command = plan
  variables { monitor_config = { interval_in_seconds = 10, timeout_in_seconds = 10 } }
  expect_failures = [var.monitor_config]
}

run "rejects_duplicate_priorities" {
  command = plan
  variables {
    traffic_routing_method = "Priority"
    external_endpoints     = { a = { target = "a.example.com", priority = 1 }, b = { target = "b.example.com", priority = 1 } }
  }
  expect_failures = [azurerm_traffic_manager_profile.main]
}

run "rejects_priority_routing_without_priority" {
  command = plan
  variables {
    traffic_routing_method = "Priority"
    external_endpoints     = { a = { target = "a.example.com" } }
  }
  expect_failures = [azurerm_traffic_manager_profile.main]
}

run "rejects_performance_without_location" {
  command = plan
  variables { external_endpoints = { a = { target = "a.example.com" } } }
  expect_failures = [azurerm_traffic_manager_profile.main]
}

run "rejects_geographic_without_mapping" {
  command = plan
  variables {
    traffic_routing_method = "Geographic"
    external_endpoints     = { a = { target = "a.example.com" } }
  }
  expect_failures = [azurerm_traffic_manager_profile.main]
}

run "rejects_multivalue_azure_endpoint" {
  command = plan
  variables {
    traffic_routing_method = "MultiValue"
    max_return             = 1
    azure_endpoints        = { a = { target_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/pip-test" } }
  }
  expect_failures = [azurerm_traffic_manager_profile.main]
}

run "rejects_diagnostics_without_destination" {
  command = plan
  variables { diagnostic_settings = { none = {} } }
  expect_failures = [var.diagnostic_settings]
}

run "lock" {
  command = apply
  variables { lock = { kind = "CanNotDelete" } }

  assert {
    condition     = azurerm_management_lock.main[0].lock_level == "CanNotDelete" && azurerm_management_lock.main[0].name == "lock-CanNotDelete"
    error_message = "lock must create a management lock on the profile."
  }
}

run "rejects_unknown_lock_kind" {
  command = plan
  variables { lock = { kind = "Delete" } }
  expect_failures = [var.lock]
}

run "rejects_multivalue_nested_endpoint" {
  command = plan
  variables {
    traffic_routing_method = "MultiValue"
    max_return             = 1
    nested_endpoints       = { a = { target_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/trafficManagerProfiles/child" } }
  }
  expect_failures = [azurerm_traffic_manager_profile.main]
}

run "rejects_subnet_without_last_or_scope" {
  command = plan
  variables {
    traffic_routing_method = "Subnet"
    external_endpoints     = { a = { target = "a.example.com", subnets = [{ first = "192.0.2.0" }] } }
  }
  expect_failures = [var.external_endpoints]
}

run "rejects_subnet_with_last_and_scope" {
  command = plan
  variables {
    traffic_routing_method = "Subnet"
    external_endpoints     = { a = { target = "a.example.com", subnets = [{ first = "192.0.2.0", last = "192.0.2.9", scope = 24 }] } }
  }
  expect_failures = [var.external_endpoints]
}
