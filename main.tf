##-----------------------------------------------------------------------------
## Tagging Module - Applies standard tags to all resources
##-----------------------------------------------------------------------------
module "labels" {
  source          = "terraform-az-modules/tags/azurerm"
  version         = "1.0.2"
  name            = var.custom_name == null ? var.name : var.custom_name
  location        = var.location
  environment     = var.environment
  managedby       = var.managedby
  label_order     = var.label_order
  repository      = var.repository
  deployment_mode = var.deployment_mode
  extra_tags      = var.extra_tags
}

##-----------------------------------------------------------------------------
## Traffic Manager Profile
##-----------------------------------------------------------------------------
resource "azurerm_traffic_manager_profile" "main" {
  count                  = var.enabled ? 1 : 0
  name                   = local.profile_name
  resource_group_name    = var.resource_group_name
  profile_status         = var.profile_enabled ? "Enabled" : "Disabled"
  traffic_routing_method = var.traffic_routing_method
  traffic_view_enabled   = var.traffic_view_enabled
  max_return             = var.max_return
  tags                   = module.labels.tags

  dns_config {
    relative_name = coalesce(var.dns_relative_name, local.profile_name)
    ttl           = var.dns_ttl
  }

  monitor_config {
    protocol                     = var.monitor_config.protocol
    port                         = var.monitor_config.port
    path                         = var.monitor_config.protocol == "TCP" ? null : coalesce(var.monitor_config.path, "/")
    expected_status_code_ranges  = var.monitor_config.expected_status_code_ranges
    interval_in_seconds          = var.monitor_config.interval_in_seconds
    timeout_in_seconds           = local.monitor_timeout
    tolerated_number_of_failures = var.monitor_config.tolerated_number_of_failures

    dynamic "custom_header" {
      for_each = var.monitor_config.custom_headers
      content {
        name  = custom_header.key
        value = custom_header.value
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.traffic_routing_method != "Priority" || length(local.priorities) == length(local.all_endpoints)
      error_message = "Every endpoint needs a priority when traffic_routing_method is Priority."
    }
    precondition {
      condition     = length(local.priorities) == length(distinct(local.priorities))
      error_message = "Endpoint priorities must be unique across azure_endpoints, external_endpoints and nested_endpoints."
    }
    precondition {
      condition     = var.traffic_routing_method != "Geographic" || alltrue([for e in local.all_endpoints : length(e.geo_mappings) > 0])
      error_message = "Every endpoint needs geo_mappings when traffic_routing_method is Geographic."
    }
    precondition {
      condition     = length(local.geo_mappings) == length(distinct(local.geo_mappings))
      error_message = "A geographic region can be mapped to one endpoint only."
    }
    precondition {
      condition = var.traffic_routing_method != "Performance" || alltrue([
        for e in concat(values(var.external_endpoints), values(var.nested_endpoints)) : e.endpoint_location != null
      ])
      error_message = "External and nested endpoints need endpoint_location when traffic_routing_method is Performance."
    }
    precondition {
      condition     = var.traffic_routing_method != "MultiValue" || (length(var.azure_endpoints) == 0 && length(var.nested_endpoints) == 0)
      error_message = "MultiValue routing supports external_endpoints with IP address targets only."
    }
  }
}

##-----------------------------------------------------------------------------
## Azure Endpoints
##-----------------------------------------------------------------------------
resource "azurerm_traffic_manager_azure_endpoint" "main" {
  for_each             = var.enabled ? var.azure_endpoints : {}
  name                 = coalesce(each.value.name, each.key)
  profile_id           = azurerm_traffic_manager_profile.main[0].id
  target_resource_id   = each.value.target_resource_id
  always_serve_enabled = each.value.always_serve_enabled
  enabled              = each.value.enabled
  weight               = each.value.weight
  priority             = each.value.priority
  geo_mappings         = each.value.geo_mappings

  dynamic "custom_header" {
    for_each = each.value.custom_headers
    content {
      name  = custom_header.key
      value = custom_header.value
    }
  }

  dynamic "subnet" {
    for_each = each.value.subnets
    content {
      first = subnet.value.first
      last  = subnet.value.last
      scope = subnet.value.scope
    }
  }
}

##-----------------------------------------------------------------------------
## External Endpoints
##-----------------------------------------------------------------------------
resource "azurerm_traffic_manager_external_endpoint" "main" {
  for_each             = var.enabled ? var.external_endpoints : {}
  name                 = coalesce(each.value.name, each.key)
  profile_id           = azurerm_traffic_manager_profile.main[0].id
  target               = each.value.target
  endpoint_location    = each.value.endpoint_location
  always_serve_enabled = each.value.always_serve_enabled
  enabled              = each.value.enabled
  weight               = each.value.weight
  priority             = each.value.priority
  geo_mappings         = each.value.geo_mappings

  dynamic "custom_header" {
    for_each = each.value.custom_headers
    content {
      name  = custom_header.key
      value = custom_header.value
    }
  }

  dynamic "subnet" {
    for_each = each.value.subnets
    content {
      first = subnet.value.first
      last  = subnet.value.last
      scope = subnet.value.scope
    }
  }
}

##-----------------------------------------------------------------------------
## Nested Endpoints
##-----------------------------------------------------------------------------
resource "azurerm_traffic_manager_nested_endpoint" "main" {
  for_each                              = var.enabled ? var.nested_endpoints : {}
  name                                  = coalesce(each.value.name, each.key)
  profile_id                            = azurerm_traffic_manager_profile.main[0].id
  target_resource_id                    = each.value.target_resource_id
  endpoint_location                     = each.value.endpoint_location
  minimum_child_endpoints               = each.value.minimum_child_endpoints
  minimum_required_child_endpoints_ipv4 = each.value.minimum_required_child_endpoints_ipv4
  minimum_required_child_endpoints_ipv6 = each.value.minimum_required_child_endpoints_ipv6
  enabled                               = each.value.enabled
  weight                                = each.value.weight
  priority                              = each.value.priority
  geo_mappings                          = each.value.geo_mappings

  dynamic "custom_header" {
    for_each = each.value.custom_headers
    content {
      name  = custom_header.key
      value = custom_header.value
    }
  }

  dynamic "subnet" {
    for_each = each.value.subnets
    content {
      first = subnet.value.first
      last  = subnet.value.last
      scope = subnet.value.scope
    }
  }
}

##-----------------------------------------------------------------------------
## Diagnostic Settings
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "main" {
  for_each                       = var.enabled ? var.diagnostic_settings : {}
  name                           = coalesce(each.value.name, var.resource_position_prefix ? format("diag-%s-%s", local.profile_name, each.key) : format("%s-%s-diag", local.profile_name, each.key))
  target_resource_id             = azurerm_traffic_manager_profile.main[0].id
  log_analytics_workspace_id     = each.value.workspace_resource_id
  log_analytics_destination_type = each.value.log_analytics_destination_type
  storage_account_id             = each.value.storage_account_resource_id
  eventhub_authorization_rule_id = each.value.event_hub_authorization_rule_resource_id
  eventhub_name                  = each.value.event_hub_name
  partner_solution_id            = each.value.marketplace_partner_resource_id

  dynamic "enabled_log" {
    for_each = each.value.log_categories
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_log" {
    for_each = each.value.log_groups
    content {
      category_group = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = each.value.metric_categories
    content {
      category = enabled_metric.value
    }
  }
}

##-----------------------------------------------------------------------------
## Management Lock - created last, so it is also removed first
##-----------------------------------------------------------------------------
resource "azurerm_management_lock" "main" {
  count      = var.enabled && var.lock != null ? 1 : 0
  name       = coalesce(var.lock.name, "lock-${var.lock.kind}")
  scope      = azurerm_traffic_manager_profile.main[0].id
  lock_level = var.lock.kind
  notes      = "Managed by Terraform. Protects the Traffic Manager profile and its DNS name."

  depends_on = [
    azurerm_traffic_manager_azure_endpoint.main,
    azurerm_traffic_manager_external_endpoint.main,
    azurerm_traffic_manager_nested_endpoint.main,
    azurerm_monitor_diagnostic_setting.main,
  ]
}
