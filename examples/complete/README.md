<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | >= 5.0.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_log_analytics"></a> [log\_analytics](#module\_log\_analytics) | terraform-az-modules/log-analytics/azurerm | 2.1.1 |
| <a name="module_resource_group"></a> [resource\_group](#module\_resource\_group) | terraform-az-modules/resource-group/azurerm | 1.0.4 |
| <a name="module_traffic_manager"></a> [traffic\_manager](#module\_traffic\_manager) | ../.. | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_public_ip.main](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/public_ip) | resource |

## Inputs

No inputs.

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_fqdn"></a> [fqdn](#output\_fqdn) | FQDN of the Traffic Manager profile. |
| <a name="output_name"></a> [name](#output\_name) | Name of the Traffic Manager profile. |
| <a name="output_resource_id"></a> [resource\_id](#output\_resource\_id) | ID of the Traffic Manager profile. |
<!-- END_TF_DOCS -->