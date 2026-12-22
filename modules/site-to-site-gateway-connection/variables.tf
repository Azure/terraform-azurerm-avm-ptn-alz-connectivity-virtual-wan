variable "vpn_site_connection" {
  type = map(object({
    name               = string
    remote_vpn_site_id = string
    vpn_gateway_id     = string
    vpn_links = list(object({
      name                 = string
      egress_nat_rule_ids  = optional(list(string))
      ingress_nat_rule_ids = optional(list(string))
      # ID of the link to VPN site. Links are created in the VPN site module.
      vpn_site_link_id    = string
      bandwidth_mbps      = optional(number)
      bgp_enabled         = optional(bool)
      connection_mode     = optional(string)
      dpd_timeout_seconds = optional(number)

      ipsec_policy = optional(object({
        dh_group                 = string
        ike_encryption_algorithm = string
        ike_integrity_algorithm  = string
        encryption_algorithm     = string
        integrity_algorithm      = string
        pfs_group                = string
        sa_data_size_kb          = string
        sa_lifetime_sec          = string
      }))
      protocol                              = optional(string)
      ratelimit_enabled                     = optional(bool)
      route_weight                          = optional(number)
      shared_key                            = optional(string)
      local_azure_ip_address_enabled        = optional(bool)
      policy_based_traffic_selector_enabled = optional(bool)
      custom_bgp_addresses = optional(list(object({
        ip_address          = string
        ip_configuration_id = string
      })))
    }))
    internet_security_enabled = optional(bool)
    routing = optional(object({
      associated_route_table = string
      propagated_route_table = optional(object({
        route_table_ids = optional(list(string))
        labels          = optional(list(string))
      }))
      inbound_route_map_id  = optional(string)
      outbound_route_map_id = optional(string)
    }))
    traffic_selector_policy = optional(object({
      local_address_ranges  = list(string)
      remote_address_ranges = list(string)
    }))
  }))
  description = "S2S VPN Site Connections parameter"
}

variable "enable_telemetry" {
  type        = bool
  default     = true
  description = <<DESCRIPTION
This variable controls whether or not telemetry is enabled for the module.
For more information see <https://aka.ms/avm/telemetryinfo>.
If it is set to false, then no telemetry will be collected.
DESCRIPTION
  nullable    = false
}

variable "ignore_body_changes" {
  type = object({
    network_vpn_gateways_vpn_connections = optional(list(string), [])
  })
  default     = {}
  description = <<DESCRIPTION
(Optional) Body property paths whose changes the `azapi` provider ignores after creation, letting an out-of-band controller own those properties without producing perpetual `terraform plan` drift.

- `network_vpn_gateways_vpn_connections` - (Optional) Ignored body paths for the VPN gateway connection, in dot notation relative to the request body, for example `["properties.vpnLinkConnections"]`. Default `[]`.

While a path is ignored, configuration changes at that path are no longer sent to Azure. The value is write-only provider state, so a change only takes effect after an `apply`, and supplying a non-empty list requires Terraform 1.11 or later.
DESCRIPTION
  nullable    = false

  validation {
    condition     = alltrue([for path in var.ignore_body_changes.network_vpn_gateways_vpn_connections : length(trimspace(path)) > 0])
    error_message = "Every ignore_body_changes.network_vpn_gateways_vpn_connections entry must be a non-empty body path in dot notation, for example \"properties.vpnLinkConnections\"."
  }
}

variable "location" {
  type        = string
  default     = null
  description = "The Azure region for this module's resources or telemetry deployment."

  validation {
    condition     = !var.enable_telemetry || var.location != null
    error_message = "The location must not be null when telemetry is enabled."
  }
}

variable "resource_types" {
  type = object({
    network_vpn_gateways_vpn_connections = optional(string, "Microsoft.Network/vpnGateways/vpnConnections@2025-07-01")
  })
  default     = {}
  description = <<DESCRIPTION
(Optional) The Azure resource type and API version used for each resource created by this module.

- `network_vpn_gateways_vpn_connections` - (Optional) The type and API version of the VPN gateway connection. Default `Microsoft.Network/vpnGateways/vpnConnections@2025-07-01`.
DESCRIPTION
  nullable    = false
}

variable "retry" {
  type = object({
    error_message_regex = optional(list(string), [
      "ReferencedResourceNotProvisioned",
      "AnotherOperationInProgress",
      "(?s)OperationNotAllowed.*Updating",
    ])
    interval_seconds     = optional(number, 10)
    max_interval_seconds = optional(number, 180)
  })
  default     = {}
  description = <<DESCRIPTION
(Optional) Retry configuration for the resource operations.

`error_message_regex` is matched against the ARM error MESSAGE. It defaults to
`["ReferencedResourceNotProvisioned", "AnotherOperationInProgress", "(?s)OperationNotAllowed.*Updating"]`.

The last two entries exist because this module writes a CHILD of a vpn gateway
(`Microsoft.Network/vpnGateways/vpnConnections`). A write to the parent gateway -- including a
tags-only change -- returns to Terraform while the RP keeps the gateway, and its connections, in
`provisioningState: Updating` for minutes afterwards. A connection write landing in that window
fails with a transient `409`. Retrying is the mitigation.

The `(?s)` prefix is required, not stylistic: the provider matches against a multi-line rendering of
the error in which the code and the `Updating` state never share a line, and Go's `.` does not cross
a newline without it.

Setting this attribute REPLACES the whole list rather than adding to it, so an override that drops
those entries also drops the mitigation.
DESCRIPTION
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default     = {}
  description = <<DESCRIPTION
(Optional) Timeouts for the resource operations.

Any attribute left unset falls back, per resource, to the timeout default of the `azurerm` resource this module replaced, rather than to a single blanket value. The fallbacks and their source lines are in `local.timeouts` in `main.tf`. See "Design notes -> Per-resource timeout defaults" in `_header.md`.
DESCRIPTION
}
