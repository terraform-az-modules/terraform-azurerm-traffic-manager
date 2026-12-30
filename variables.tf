
##-----------------------------------------------------------------------------
## Naming convention
##-----------------------------------------------------------------------------
variable "custom_name" {
  type        = string
  default     = null
  description = "Override default naming convention"
}

variable "resource_position_prefix" {
  type        = bool
  default     = true
  description = <<EOT
Controls the placement of the resource type keyword (e.g., "traf") in the resource name.

- If true, the keyword is prepended: "traf-core-dev".
- If false, the keyword is appended: "core-dev-traf".

This helps maintain naming consistency based on organizational preferences.
EOT
}

##-----------------------------------------------------------------------------
## Labels
##-----------------------------------------------------------------------------
variable "name" {
  type        = string
  default     = null
  description = "Name  (e.g. `app` or `cluster`)."
}

variable "location" {
  type        = string
  default     = null
  description = "Location label used in resource names and tags (e.g. `canadacentral`). Required while `label_order` includes `location`. Traffic Manager itself is a global resource and has no region."
}

variable "environment" {
  type        = string
  default     = null
  description = "Environment (e.g. `prod`, `dev`, `staging`)."
}

variable "managedby" {
  type        = string
  default     = "terraform-az-modules"
  description = "ManagedBy, eg 'terraform-az-modules'."
}

variable "label_order" {
  type        = list(string)
  default     = ["name", "environment", "location"]
  description = "The order of labels used to construct resource names or tags. If not specified, defaults to ['name', 'environment', 'location']."
}

variable "repository" {
  type        = string
  default     = "https://github.com/terraform-az-modules/terraform-azurerm-traffic-manager"
  description = "Terraform current module repo"

  validation {
    # regex(...) fails if it cannot find a match
    condition     = can(regex("^https://", var.repository))
    error_message = "The module-repo value must be a valid Git repo link."
  }
}

variable "deployment_mode" {
  type        = string
  default     = "terraform"
  description = "Specifies how the infrastructure/resource is deployed"
}

variable "extra_tags" {
  type        = map(string)
  default     = null
  description = "Variable to pass extra tags."
}

##-----------------------------------------------------------------------------
## Global Variables
##-----------------------------------------------------------------------------
variable "enabled" {
  type        = bool
  default     = true
  description = "Set to false to prevent the module from creating any resources."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group in which to create the Traffic Manager profile."
}

##-----------------------------------------------------------------------------
## Traffic Manager Profile Variables
##-----------------------------------------------------------------------------
variable "profile_enabled" {
  type        = bool
  default     = true
  description = "Whether the profile answers DNS queries. Set to false to keep the profile but stop routing traffic."
}

variable "traffic_routing_method" {
  type        = string
  default     = "Performance"
  description = "Traffic routing method: `Performance`, `Priority`, `Weighted`, `Geographic`, `MultiValue` or `Subnet`."

  validation {
    condition     = contains(["Performance", "Priority", "Weighted", "Geographic", "MultiValue", "Subnet"], var.traffic_routing_method)
    error_message = "traffic_routing_method must be Performance, Priority, Weighted, Geographic, MultiValue or Subnet."
  }
}

variable "traffic_view_enabled" {
  type        = bool
  default     = false
  description = "Enable Traffic View, which reports where users connect from and the latency they see. Billed per data point."
}

variable "max_return" {
  type        = number
  default     = null
  description = "Number of endpoints returned per DNS query, 1 to 8. Required with `MultiValue` routing and not allowed with any other method."

  validation {
    condition     = (var.max_return != null) == (var.traffic_routing_method == "MultiValue")
    error_message = "max_return must be set when traffic_routing_method is MultiValue, and only then."
  }

  validation {
    condition     = var.max_return == null ? true : var.max_return >= 1 && var.max_return <= 8
    error_message = "max_return must be between 1 and 8."
  }
}

variable "dns_relative_name" {
  type        = string
  default     = null
  description = "Relative DNS name, giving `<name>.trafficmanager.net`. Must be globally unique. Defaults to the profile name. Changing this forces a new resource to be created."
}

variable "dns_ttl" {
  type        = number
  default     = 60
  description = "DNS time to live in seconds. Lower values fail over faster and cause more (billed) queries."

  validation {
    condition     = var.dns_ttl >= 0 && var.dns_ttl <= 2147483647
    error_message = "dns_ttl must be between 0 and 2147483647."
  }
}

variable "monitor_config" {
  type = object({
    protocol                     = optional(string, "HTTPS")
    port                         = optional(number, 443)
    path                         = optional(string)
    expected_status_code_ranges  = optional(list(string), [])
    interval_in_seconds          = optional(number, 30)
    timeout_in_seconds           = optional(number)
    tolerated_number_of_failures = optional(number, 3)
    custom_headers               = optional(map(string), {})
  })
  default     = {}
  nullable    = false
  description = <<EOT
Endpoint health probe settings.

- `protocol` - (Optional) `HTTPS`, `HTTP` or `TCP`. Default `HTTPS`.
- `port` - (Optional) Probe port. Default `443`.
- `path` - (Optional) Probe path. Default `/` for HTTP and HTTPS. Not allowed for TCP.
- `expected_status_code_ranges` - (Optional) Healthy status codes, e.g. `["200-299"]`. Azure expects 200 when unset. Not allowed for TCP.
- `interval_in_seconds` - (Optional) `30` (normal) or `10` (fast probing, extra cost). Default `30`.
- `timeout_in_seconds` - (Optional) 5 to 10 with a 30 second interval, 5 to 9 with a 10 second interval. Defaults to the maximum for the interval.
- `tolerated_number_of_failures` - (Optional) Failures allowed before an endpoint is unhealthy, 0 to 9. Default `3`.
- `custom_headers` - (Optional) Headers sent with the probe, as name => value. Not allowed for TCP.
EOT

  validation {
    condition     = contains(["HTTPS", "HTTP", "TCP"], var.monitor_config.protocol)
    error_message = "monitor_config.protocol must be HTTPS, HTTP or TCP."
  }

  validation {
    condition     = var.monitor_config.port >= 1 && var.monitor_config.port <= 65535
    error_message = "monitor_config.port must be between 1 and 65535."
  }

  validation {
    condition     = var.monitor_config.protocol != "TCP" || (var.monitor_config.path == null && length(var.monitor_config.expected_status_code_ranges) == 0 && length(var.monitor_config.custom_headers) == 0)
    error_message = "monitor_config path, expected_status_code_ranges and custom_headers cannot be set when protocol is TCP."
  }

  validation {
    condition     = contains([10, 30], var.monitor_config.interval_in_seconds)
    error_message = "monitor_config.interval_in_seconds must be 10 or 30."
  }

  validation {
    condition     = var.monitor_config.timeout_in_seconds == null ? true : var.monitor_config.timeout_in_seconds >= 5 && var.monitor_config.timeout_in_seconds <= (var.monitor_config.interval_in_seconds == 10 ? 9 : 10)
    error_message = "monitor_config.timeout_in_seconds must be 5 to 10 with a 30 second interval, or 5 to 9 with a 10 second interval."
  }

  validation {
    condition     = var.monitor_config.tolerated_number_of_failures >= 0 && var.monitor_config.tolerated_number_of_failures <= 9
    error_message = "monitor_config.tolerated_number_of_failures must be between 0 and 9."
  }
}

##-----------------------------------------------------------------------------
## Endpoint Variables
##-----------------------------------------------------------------------------
variable "azure_endpoints" {
  type = map(object({
    target_resource_id   = string
    name                 = optional(string)
    enabled              = optional(bool, true)
    weight               = optional(number, 1)
    priority             = optional(number)
    always_serve_enabled = optional(bool, false)
    geo_mappings         = optional(list(string), [])
    custom_headers       = optional(map(string), {})
    subnets = optional(list(object({
      first = string
      last  = optional(string)
      scope = optional(number)
    })), [])
  }))
  default     = {}
  nullable    = false
  description = <<EOT
Azure endpoints (public IPs, app services and other Azure resources), keyed by any static name.

- `target_resource_id` - (Required) ID of the Azure resource. A public IP needs a DNS label.
- `always_serve_enabled` - (Optional) Keep the endpoint in rotation without health probes. Default `false`.
- `name` - (Optional) Endpoint name. Defaults to the map key.
- `enabled` - (Optional) Whether the endpoint receives traffic. Default `true`.
- `weight` - (Optional) Share of traffic for `Weighted` routing, 1 to 1000. Default `1`.
- `priority` - (Optional) Order for `Priority` routing, 1 to 1000, unique across all endpoints. Required for `Priority` routing.
- `geo_mappings` - (Optional) Region codes for `Geographic` routing, e.g. `WORLD`, `GEO-EU`, `DE`. Required for `Geographic` routing.
- `custom_headers` - (Optional) Headers sent with the health probe, as name => value.
- `subnets` - (Optional) Client address ranges for `Subnet` routing. Set `first` with exactly one of `last` (end address) or `scope` (prefix length, e.g. `24`).
EOT

  validation {
    condition     = alltrue([for e in var.azure_endpoints : e.weight >= 1 && e.weight <= 1000 && floor(e.weight) == e.weight])
    error_message = "azure_endpoints[*].weight must be a whole number between 1 and 1000."
  }

  validation {
    condition     = alltrue([for e in var.azure_endpoints : e.priority == null ? true : e.priority >= 1 && e.priority <= 1000 && floor(e.priority) == e.priority])
    error_message = "azure_endpoints[*].priority must be a whole number between 1 and 1000."
  }

  validation {
    condition     = alltrue(flatten([for e in var.azure_endpoints : [for r in e.subnets : (r.last == null) != (r.scope == null)]]))
    error_message = "azure_endpoints[*].subnets entries need exactly one of last or scope."
  }
}

variable "external_endpoints" {
  type = map(object({
    target               = string
    name                 = optional(string)
    enabled              = optional(bool, true)
    weight               = optional(number, 1)
    priority             = optional(number)
    endpoint_location    = optional(string)
    always_serve_enabled = optional(bool, false)
    geo_mappings         = optional(list(string), [])
    custom_headers       = optional(map(string), {})
    subnets = optional(list(object({
      first = string
      last  = optional(string)
      scope = optional(number)
    })), [])
  }))
  default     = {}
  nullable    = false
  description = <<EOT
External endpoints (hosts outside this Azure subscription, or IP addresses for `MultiValue`), keyed by any static name.

- `target` - (Required) FQDN or IP address of the endpoint.
- `endpoint_location` - (Optional) Azure region of the endpoint. Required for `Performance` routing.
- `always_serve_enabled` - (Optional) Keep the endpoint in rotation without health probes. Default `false`.
- `name` - (Optional) Endpoint name. Defaults to the map key.
- `enabled` - (Optional) Whether the endpoint receives traffic. Default `true`.
- `weight` - (Optional) Share of traffic for `Weighted` routing, 1 to 1000. Default `1`.
- `priority` - (Optional) Order for `Priority` routing, 1 to 1000, unique across all endpoints. Required for `Priority` routing.
- `geo_mappings` - (Optional) Region codes for `Geographic` routing, e.g. `WORLD`, `GEO-EU`, `DE`. Required for `Geographic` routing.
- `custom_headers` - (Optional) Headers sent with the health probe, as name => value.
- `subnets` - (Optional) Client address ranges for `Subnet` routing. Set `first` with exactly one of `last` (end address) or `scope` (prefix length, e.g. `24`).
EOT

  validation {
    condition     = alltrue([for e in var.external_endpoints : e.weight >= 1 && e.weight <= 1000 && floor(e.weight) == e.weight])
    error_message = "external_endpoints[*].weight must be a whole number between 1 and 1000."
  }

  validation {
    condition     = alltrue([for e in var.external_endpoints : e.priority == null ? true : e.priority >= 1 && e.priority <= 1000 && floor(e.priority) == e.priority])
    error_message = "external_endpoints[*].priority must be a whole number between 1 and 1000."
  }

  validation {
    condition     = alltrue(flatten([for e in var.external_endpoints : [for r in e.subnets : (r.last == null) != (r.scope == null)]]))
    error_message = "external_endpoints[*].subnets entries need exactly one of last or scope."
  }
}

variable "nested_endpoints" {
  type = map(object({
    target_resource_id                    = string
    name                                  = optional(string)
    enabled                               = optional(bool, true)
    weight                                = optional(number, 1)
    priority                              = optional(number)
    minimum_child_endpoints               = optional(number, 1)
    minimum_required_child_endpoints_ipv4 = optional(number)
    minimum_required_child_endpoints_ipv6 = optional(number)
    endpoint_location                     = optional(string)
    geo_mappings                          = optional(list(string), [])
    custom_headers                        = optional(map(string), {})
    subnets = optional(list(object({
      first = string
      last  = optional(string)
      scope = optional(number)
    })), [])
  }))
  default     = {}
  nullable    = false
  description = <<EOT
Nested endpoints (other Traffic Manager profiles), keyed by any static name.

- `target_resource_id` - (Required) ID of the child Traffic Manager profile.
- `minimum_child_endpoints` - (Optional) Healthy endpoints the child needs to receive traffic. Default `1`.
- `minimum_required_child_endpoints_ipv4` - (Optional) Healthy IPv4 endpoints the child needs.
- `minimum_required_child_endpoints_ipv6` - (Optional) Healthy IPv6 endpoints the child needs.
- `endpoint_location` - (Optional) Azure region of the endpoint. Required for `Performance` routing.
- `name` - (Optional) Endpoint name. Defaults to the map key.
- `enabled` - (Optional) Whether the endpoint receives traffic. Default `true`.
- `weight` - (Optional) Share of traffic for `Weighted` routing, 1 to 1000. Default `1`.
- `priority` - (Optional) Order for `Priority` routing, 1 to 1000, unique across all endpoints. Required for `Priority` routing.
- `geo_mappings` - (Optional) Region codes for `Geographic` routing, e.g. `WORLD`, `GEO-EU`, `DE`. Required for `Geographic` routing.
- `custom_headers` - (Optional) Headers sent with the health probe, as name => value.
- `subnets` - (Optional) Client address ranges for `Subnet` routing. Set `first` with exactly one of `last` (end address) or `scope` (prefix length, e.g. `24`).
EOT

  validation {
    condition     = alltrue([for e in var.nested_endpoints : e.weight >= 1 && e.weight <= 1000 && floor(e.weight) == e.weight])
    error_message = "nested_endpoints[*].weight must be a whole number between 1 and 1000."
  }

  validation {
    condition     = alltrue([for e in var.nested_endpoints : e.priority == null ? true : e.priority >= 1 && e.priority <= 1000 && floor(e.priority) == e.priority])
    error_message = "nested_endpoints[*].priority must be a whole number between 1 and 1000."
  }

  validation {
    condition     = alltrue(flatten([for e in var.nested_endpoints : [for r in e.subnets : (r.last == null) != (r.scope == null)]]))
    error_message = "nested_endpoints[*].subnets entries need exactly one of last or scope."
  }

  validation {
    condition     = alltrue([for e in var.nested_endpoints : e.minimum_child_endpoints >= 1])
    error_message = "nested_endpoints[*].minimum_child_endpoints must be 1 or more."
  }
}

##-----------------------------------------------------------------------------
## Diagnostic Settings Variables
##-----------------------------------------------------------------------------
variable "diagnostic_settings" {
  type = map(object({
    name                                     = optional(string)
    log_categories                           = optional(set(string), ["ProbeHealthStatusEvents"])
    log_groups                               = optional(set(string), [])
    metric_categories                        = optional(set(string), ["AllMetrics"])
    log_analytics_destination_type           = optional(string)
    workspace_resource_id                    = optional(string)
    storage_account_resource_id              = optional(string)
    event_hub_authorization_rule_resource_id = optional(string)
    event_hub_name                           = optional(string)
    marketplace_partner_resource_id          = optional(string)
  }))
  default     = {}
  nullable    = false
  description = <<EOT
Diagnostic settings for the Traffic Manager profile, keyed by any static name. Each needs at least one destination.

- `name` - (Optional) Setting name. Defaults to a name built from the profile name and the key.
- `log_categories` - (Optional) Log categories. Default `["ProbeHealthStatusEvents"]`, the only category Traffic Manager has.
- `log_groups` - (Optional) Log category groups. Default `[]`. Set `log_categories = []` when using groups.
- `metric_categories` - (Optional) Metric categories. Default `["AllMetrics"]`.
- `log_analytics_destination_type` - (Optional) `Dedicated` or `AzureDiagnostics`. Unset leaves the choice to Azure.
- `workspace_resource_id` - (Optional) Log Analytics workspace ID.
- `storage_account_resource_id` - (Optional) Storage account ID.
- `event_hub_authorization_rule_resource_id` - (Optional) Event Hub namespace authorization rule ID.
- `event_hub_name` - (Optional) Event Hub name.
- `marketplace_partner_resource_id` - (Optional) Marketplace partner solution ID.
EOT

  validation {
    condition = alltrue([for v in var.diagnostic_settings :
      v.workspace_resource_id != null || v.storage_account_resource_id != null || v.event_hub_authorization_rule_resource_id != null || v.marketplace_partner_resource_id != null
    ])
    error_message = "Each diagnostic_settings entry needs a workspace, storage account, event hub or marketplace partner destination."
  }

  validation {
    condition     = alltrue([for v in var.diagnostic_settings : v.log_analytics_destination_type == null ? true : contains(["Dedicated", "AzureDiagnostics"], v.log_analytics_destination_type)])
    error_message = "diagnostic_settings[*].log_analytics_destination_type must be Dedicated or AzureDiagnostics."
  }
}

##-----------------------------------------------------------------------------
## Management Lock Variables
##-----------------------------------------------------------------------------
variable "lock" {
  type = object({
    kind = string
    name = optional(string)
  })
  default     = null
  description = <<EOT
Management lock on the Traffic Manager profile. Default `null` (no lock). Remove the lock before removing endpoints or destroying the profile.

- `kind` - (Required) `CanNotDelete` or `ReadOnly`. `ReadOnly` also blocks changes to the profile and its endpoints.
- `name` - (Optional) Lock name. Defaults to `lock-<kind>`.
EOT

  validation {
    condition     = var.lock == null ? true : contains(["CanNotDelete", "ReadOnly"], var.lock.kind)
    error_message = "lock.kind must be CanNotDelete or ReadOnly."
  }
}
