mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-cascade"
    }
  }

  mock_data "azapi_client_config" {
    defaults = {
      subscription_id = "00000000-0000-0000-0000-000000000000"
      tenant_id       = "11111111-1111-1111-1111-111111111111"
    }
  }
}

mock_provider "random" {}

variables {
  enable_telemetry    = false
  location            = "eastus"
  resource_group_name = "rg-test"
  virtual_wan_name    = "vwan-test"
}

run "unset_inputs_produce_an_empty_cascade_payload" {
  command = plan

  assert {
    condition = (
      var.resource_types.network_azure_firewalls.insights_diagnostic_settings == null &&
      var.resource_types.network_azure_firewalls.network_azure_firewalls == null &&
      var.resource_types.network_express_route_gateways.network_express_route_gateways == null &&
      var.resource_types.network_express_route_gateways_express_route_connections.network_express_route_gateways_express_route_connections == null &&
      var.resource_types.network_virtual_hubs.network_virtual_hubs == null &&
      var.resource_types.network_virtual_hubs_hub_virtual_network_connections.network_virtual_hubs_hub_virtual_network_connections == null &&
      var.resource_types.network_vpn_gateways.network_vpn_gateways == null &&
      var.resource_types.network_vpn_gateways_vpn_connections.network_vpn_gateways_vpn_connections == null &&
      var.resource_types.network_vpn_sites.network_vpn_sites == null
    )
    error_message = "With resource_types unset every submodule slot must be null, or the cascade would override a submodule's own API version."
  }

  assert {
    condition = (
      var.resource_types.network_virtual_wans == "Microsoft.Network/virtualWans@2025-07-01" &&
      var.resource_types.resources_resource_groups == "Microsoft.Resources/resourceGroups@2025-04-01"
    )
    error_message = "This module's own resource_types keys must keep their inline defaults."
  }

  assert {
    condition = (
      var.timeouts.create == null &&
      var.timeouts.read == null &&
      var.timeouts.update == null &&
      var.timeouts.delete == null
    )
    error_message = "With timeouts unset all four attributes must be null; a non-null value would overwrite every submodule's per-resource timeout."
  }

  assert {
    condition = (
      var.retry.error_message_regex == null &&
      var.retry.interval_seconds == null &&
      var.retry.max_interval_seconds == null
    )
    error_message = "With retry unset all three attributes must be null; a non-null value would narrow the connection submodules' retry regex lists."
  }

  assert {
    condition = (
      azapi_resource.virtual_wan[0].retry.error_message_regex != null &&
      length(azapi_resource.virtual_wan[0].retry.error_message_regex) == 1 &&
      azapi_resource.virtual_wan[0].retry.error_message_regex[0] == "ReferencedResourceNotProvisioned" &&
      azapi_resource.virtual_wan[0].retry.interval_seconds == 10 &&
      azapi_resource.virtual_wan[0].retry.max_interval_seconds == 180
    )
    error_message = "This module's own resources must still receive the historical retry defaults, now supplied by local.retry."
  }

  assert {
    condition = alltrue([
      for paths in [
        var.ignore_body_changes.network_azure_firewalls.insights_diagnostic_settings,
        var.ignore_body_changes.network_azure_firewalls.network_azure_firewalls,
        var.ignore_body_changes.network_express_route_gateways.network_express_route_gateways,
        var.ignore_body_changes.network_express_route_gateways_express_route_connections.network_express_route_gateways_express_route_connections,
        var.ignore_body_changes.network_virtual_hubs.network_virtual_hubs,
        var.ignore_body_changes.network_virtual_hubs_hub_virtual_network_connections.network_virtual_hubs_hub_virtual_network_connections,
        var.ignore_body_changes.network_vpn_gateways.network_vpn_gateways,
        var.ignore_body_changes.network_vpn_gateways_vpn_connections.network_vpn_gateways_vpn_connections,
        var.ignore_body_changes.network_vpn_sites.network_vpn_sites,
      ] : paths != null
    ])
    error_message = "Every ignore_body_changes submodule slot must be a present list, never null -- a null would fail the submodule's own validation."
  }

  assert {
    condition = alltrue([
      for paths in [
        var.ignore_body_changes.network_azure_firewalls.insights_diagnostic_settings,
        var.ignore_body_changes.network_azure_firewalls.network_azure_firewalls,
        var.ignore_body_changes.network_express_route_gateways.network_express_route_gateways,
        var.ignore_body_changes.network_express_route_gateways_express_route_connections.network_express_route_gateways_express_route_connections,
        var.ignore_body_changes.network_virtual_hubs.network_virtual_hubs,
        var.ignore_body_changes.network_virtual_hubs_hub_virtual_network_connections.network_virtual_hubs_hub_virtual_network_connections,
        var.ignore_body_changes.network_vpn_gateways.network_vpn_gateways,
        var.ignore_body_changes.network_vpn_gateways_vpn_connections.network_vpn_gateways_vpn_connections,
        var.ignore_body_changes.network_vpn_sites.network_vpn_sites,
      ] : length(paths) == 0
    ])
    error_message = "With ignore_body_changes unset every submodule slot must be empty, matching each submodule's own default."
  }
}

run "a_set_input_reaches_the_submodule_slot" {
  command = plan

  variables {
    resource_types = {
      network_virtual_hubs = {
        network_virtual_hubs = "Microsoft.Network/virtualHubs@2024-05-01"
      }
    }
    retry = {
      interval_seconds = 42
    }
    timeouts = {
      create = "7m"
    }
    ignore_body_changes = {
      network_virtual_hubs = {
        network_virtual_hubs = ["properties.sku"]
      }
    }
  }

  assert {
    condition     = var.resource_types.network_virtual_hubs.network_virtual_hubs == "Microsoft.Network/virtualHubs@2024-05-01"
    error_message = "A resource_types value set by the consumer must survive into the submodule slot."
  }

  assert {
    condition     = var.timeouts.create == "7m" && var.timeouts.read == null
    error_message = "A timeouts attribute set by the consumer must survive; the others must stay null."
  }

  assert {
    condition     = length(var.ignore_body_changes.network_virtual_hubs.network_virtual_hubs) == 1
    error_message = "An ignore_body_changes path set by the consumer must survive into the submodule slot."
  }

  assert {
    condition = (
      azapi_resource.virtual_wan[0].retry.interval_seconds == 42 &&
      length(azapi_resource.virtual_wan[0].retry.error_message_regex) == 1 &&
      azapi_resource.virtual_wan[0].retry.max_interval_seconds == 180
    )
    error_message = "A partial retry override must apply, and must not blank the attributes local.retry still supplies."
  }
}

run "the_call_sites_pass_the_consumer_value_not_this_modules_own" {
  command = apply

  variables {
    virtual_hubs = {
      hub_a = {
        name                = "vhub-cascade"
        location            = "eastus"
        resource_group_name = "rg-test"
        address_prefix      = "10.0.0.0/23"
      }
    }
    expressroute_gateways = {
      ergw_a = {
        name            = "ergw-cascade"
        virtual_hub_key = "hub_a"
      }
    }
    er_circuit_connections = {
      conn_a = {
        name                             = "erconn-cascade"
        express_route_gateway_key        = "ergw_a"
        express_route_circuit_peering_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteCircuits/erc-test/peerings/AzurePrivatePeering"
      }
    }
  }

  assert {
    condition     = module.er_connections.resource[0].retry.error_message_regex != null
    error_message = "The er_connections call site must not deliver a null retry.error_message_regex."
  }

  assert {
    condition     = length(module.er_connections.resource[0].retry.error_message_regex) == 3
    error_message = "The er_connections call site must leave the submodule on its OWN three-entry retry regex list. One entry means this module cascaded local.retry instead of var.retry."
  }

  assert {
    condition = (
      module.er_connections.resource[0].timeouts.create == "30m" &&
      module.er_connections.resource[0].timeouts.read == "5m" &&
      module.er_connections.resource[0].timeouts.update == "30m" &&
      module.er_connections.resource[0].timeouts.delete == "30m"
    )
    error_message = "The er_connections call site must leave the submodule on its own per-resource timeout fallbacks."
  }

  assert {
    condition     = module.er_connections.resource[0].type == "Microsoft.Network/expressRouteGateways/expressRouteConnections@2025-07-01"
    error_message = "The er_connections call site must leave the submodule on its own declared API version."
  }
}
