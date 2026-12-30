##-----------------------------------------------------------------------------
## Outputs
##-----------------------------------------------------------------------------
output "resource_id" {
  value       = try(azurerm_traffic_manager_profile.main[0].id, null)
  description = "ID of the Traffic Manager profile."
}

output "name" {
  value       = try(azurerm_traffic_manager_profile.main[0].name, null)
  description = "Name of the Traffic Manager profile."
}

output "fqdn" {
  value       = try(azurerm_traffic_manager_profile.main[0].fqdn, null)
  description = "FQDN of the Traffic Manager profile. Point a CNAME record at this name."
}

output "resource" {
  value       = try(azurerm_traffic_manager_profile.main[0], null)
  description = "The whole Traffic Manager profile resource."
}

output "azure_endpoint_ids" {
  value       = { for k, v in azurerm_traffic_manager_azure_endpoint.main : k => v.id }
  description = "IDs of the Azure endpoints, by map key."
}

output "external_endpoint_ids" {
  value       = { for k, v in azurerm_traffic_manager_external_endpoint.main : k => v.id }
  description = "IDs of the external endpoints, by map key."
}

output "nested_endpoint_ids" {
  value       = { for k, v in azurerm_traffic_manager_nested_endpoint.main : k => v.id }
  description = "IDs of the nested endpoints, by map key."
}

output "tags" {
  value       = module.labels.tags
  description = "Tags applied to the resources."
}
