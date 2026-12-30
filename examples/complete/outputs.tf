##-----------------------------------------------------------------------------
## Outputs
##-----------------------------------------------------------------------------
output "resource_id" {
  value       = module.traffic_manager.resource_id
  description = "ID of the Traffic Manager profile."
}

output "name" {
  value       = module.traffic_manager.name
  description = "Name of the Traffic Manager profile."
}

output "fqdn" {
  value       = module.traffic_manager.fqdn
  description = "FQDN of the Traffic Manager profile."
}
