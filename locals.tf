##-----------------------------------------------------------------------------
## Locals
##-----------------------------------------------------------------------------
locals {
  name         = var.custom_name != null ? var.custom_name : module.labels.id
  profile_name = var.resource_position_prefix ? format("traf-%s", local.name) : format("%s-traf", local.name)

  # Traffic Manager accepts a 5 to 10 second timeout with 30 second probing, and 5 to 9 with 10 second probing.
  monitor_timeout = coalesce(var.monitor_config.timeout_in_seconds, var.monitor_config.interval_in_seconds == 10 ? 9 : 10)

  # Every endpoint, whatever its type, for the checks that apply across the profile.
  all_endpoints = concat(
    values(var.azure_endpoints),
    values(var.external_endpoints),
    values(var.nested_endpoints),
  )
  priorities   = [for e in local.all_endpoints : e.priority if e.priority != null]
  geo_mappings = flatten([for e in local.all_endpoints : e.geo_mappings])
}
