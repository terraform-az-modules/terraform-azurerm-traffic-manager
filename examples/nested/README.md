<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 4.31.0 |

## Providers

No providers.

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_child"></a> [child](#module\_child) | ../.. | n/a |
| <a name="module_parent"></a> [parent](#module\_parent) | ../.. | n/a |
| <a name="module_resource_group"></a> [resource\_group](#module\_resource\_group) | terraform-az-modules/resource-group/azurerm | 1.0.4 |

## Resources

No resources.

## Inputs

No inputs.

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_fqdn"></a> [fqdn](#output\_fqdn) | FQDN of the Traffic Manager profile. |
| <a name="output_name"></a> [name](#output\_name) | Name of the Traffic Manager profile. |
| <a name="output_resource_id"></a> [resource\_id](#output\_resource\_id) | ID of the Traffic Manager profile. |
<!-- END_TF_DOCS -->