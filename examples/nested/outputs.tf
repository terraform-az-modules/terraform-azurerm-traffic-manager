##-----------------------------------------------------------------------------
## Outputs
##-----------------------------------------------------------------------------
output "resource_id" {
  value       = module.parent.resource_id
  description = "ID of the Traffic Manager profile."
}

output "name" {
  value       = module.parent.name
  description = "Name of the Traffic Manager profile."
}

output "fqdn" {
  value       = module.parent.fqdn
  description = "FQDN of the Traffic Manager profile."
}
