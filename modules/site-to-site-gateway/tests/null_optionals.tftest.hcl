mock_provider "azapi" {}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_vpn_gateways = "Microsoft.Network/vpnGateways@2025-07-01"
  }
}

run "all_optionals_null" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-null"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
      }
    }
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.enableBgpRouteTranslationForNat == false
    error_message = "enableBgpRouteTranslationForNat must be the AzureRM schema default false when unset."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.vpnGatewayScaleUnit == 1
    error_message = "vpnGatewayScaleUnit must be the AzureRM schema default 1 when unset."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.isRoutingPreferenceInternet == false
    error_message = "isRoutingPreferenceInternet must be false when routing_preference is unset, matching the AzureRM default \"Microsoft Network\"."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.bgpSettings == null
    error_message = "bgpSettings must be null (and so pruned) when bgp_settings is unset, matching expandVPNGatewayBGPSettings returning nil."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.virtualHub.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
    error_message = "virtualHub.id must carry the configured virtual_hub_id."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].parent_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
    error_message = "parent_id must be reconstructed from the subscription in virtual_hub_id and the configured resource group."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.properties.bgpSettings)
    error_message = "The merge writer must omit bgpSettings entirely when no instance peering address is configured."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.tags)
    error_message = "The merge writer must never carry a tags key: a merge writer can never remove a tag (REG-1). Tags belong on azapi_resource_action.tags."
  }

  assert {
    condition     = azapi_resource_action.tags["gw_a"].body.properties.tags != null && length(azapi_resource_action.tags["gw_a"].body.properties.tags) == 0
    error_message = "With tags unset the tag writer must PUT an empty map, never a null and never an omitted key."
  }

  assert {
    condition     = length(output.resource_object["gw_a"].bgp_settings) == 0
    error_message = "bgp_settings must be an empty list when unset, matching flattenVPNGatewayBGPSettings on nil."
  }
}

run "all_optionals_set" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                                  = "vpngw-full"
        location                              = "uksouth"
        resource_group_name                   = "rg-test"
        virtual_hub_id                        = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
        tags                                  = { env = "test" }
        bgp_route_translation_for_nat_enabled = true
        routing_preference                    = "Internet"
        scale_unit                            = 4
        bgp_settings = {
          asn         = 65515
          peer_weight = 5
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.1"]
          }
          instance_1_bgp_peering_address = {
            custom_ips = ["169.254.22.1", "169.254.22.5"]
          }
        }
      }
    }
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.bgpSettings.asn == 65515
    error_message = "bgpSettings.asn must carry the configured ASN."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.bgpSettings.peerWeight == 5
    error_message = "bgpSettings.peerWeight must carry the configured peer weight."
  }

  assert {
    condition     = !can(azapi_resource.this["gw_a"].body.properties.bgpSettings.bgpPeeringAddresses)
    error_message = "The create body must NOT carry bgpPeeringAddresses -- ARM rejects them on create (vpn_gateway_resource.go L268-L269)."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.isRoutingPreferenceInternet == true
    error_message = "isRoutingPreferenceInternet must be true when routing_preference is \"Internet\"."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.vpnGatewayScaleUnit == 4
    error_message = "vpnGatewayScaleUnit must carry the configured scale unit."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.enableBgpRouteTranslationForNat == true
    error_message = "enableBgpRouteTranslationForNat must carry the configured value."
  }

  assert {
    condition     = length(azapi_update_resource.this["gw_a"].body.properties.bgpSettings.bgpPeeringAddresses) == 2
    error_message = "bgpPeeringAddresses must always be exactly two elements so the merge takes the positional branch rather than replacing the live array."
  }

  assert {
    condition     = tolist(azapi_update_resource.this["gw_a"].body.properties.bgpSettings.bgpPeeringAddresses[0].customBgpIpAddresses) == tolist(["169.254.21.1"])
    error_message = "Instance 0 customBgpIpAddresses must carry the configured custom_ips."
  }

  assert {
    condition     = tolist(azapi_update_resource.this["gw_a"].body.properties.bgpSettings.bgpPeeringAddresses[1].customBgpIpAddresses) == tolist(["169.254.22.1", "169.254.22.5"])
    error_message = "Instance 1 customBgpIpAddresses must carry the configured custom_ips."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.properties.virtualHub)
    error_message = "The merge writer must not declare virtualHub -- it was ForceNew under AzureRM."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.properties.isRoutingPreferenceInternet)
    error_message = "The merge writer must not declare isRoutingPreferenceInternet -- routing_preference was ForceNew under AzureRM."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.properties.bgpSettings.asn)
    error_message = "The merge writer must not declare bgpSettings.asn -- it was ForceNew under AzureRM."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.tags)
    error_message = "The merge writer must never carry a tags key: a merge writer can never remove a tag (REG-1)."
  }

  assert {
    condition     = azapi_resource_action.tags["gw_a"].body.properties.tags.env == "test"
    error_message = "The tag writer must carry the configured tags, matching AzureRM's Update at L332-L333."
  }

  assert {
    condition     = tolist(output.ip_configuration_ids["gw_a"]) == tolist(["Instance0", "Instance1"])
    error_message = "ip_configuration_ids must be the literal ARM-assigned Instance0/Instance1 values, known at plan time."
  }

  assert {
    condition     = output.resource_object["gw_a"].bgp_settings[0].instance_1_bgp_peering_address[0].ip_configuration_id == "Instance1"
    error_message = "The flattened bgp_settings must carry the per-instance ip_configuration_id in AzureRM's shape."
  }

  assert {
    condition     = length(local.full_writer_ignored_attributes) == 17
    error_message = "The full writer's ignore_changes list must hold all 16 non-skippable configurable azapi_resource attributes."
  }

  assert {
    condition     = contains(local.full_writer_ignored_attributes, "response_export_values")
    error_message = "response_export_values must be in the full writer's ignore_changes list -- it is the attribute that drove the measured spurious update."
  }

  assert {
    condition     = !contains(local.full_writer_ignored_attributes, "timeouts")
    error_message = "timeouts must NOT be silenced -- it is skip_on:update, so a diff on it makes no ARM call."
  }

  assert {
    condition     = var.timeouts.create == "90m" && var.timeouts.update == "90m" && var.timeouts.delete == "90m" && var.timeouts.read == "5m"
    error_message = "The timeout defaults must be AzureRM's own for azurerm_vpn_gateway: 90m create, 5m read, 90m update, 90m delete."
  }
}

run "single_instance_peering_address" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-one-instance"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
        bgp_settings = {
          asn         = 65515
          peer_weight = 0
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.1"]
          }
        }
      }
    }
  }

  assert {
    condition     = length(azapi_update_resource.this["gw_a"].body.properties.bgpSettings.bgpPeeringAddresses) == 2
    error_message = "bgpPeeringAddresses must still be two elements when only one instance is configured, or the merge replaces the live array."
  }

  assert {
    condition     = tolist(azapi_update_resource.this["gw_a"].body.properties.bgpSettings.bgpPeeringAddresses[0].customBgpIpAddresses) == tolist(["169.254.21.1"])
    error_message = "The configured instance must carry its custom_ips."
  }

  assert {
    condition     = length(keys(azapi_update_resource.this["gw_a"].body.properties.bgpSettings.bgpPeeringAddresses[1])) == 0
    error_message = "The unconfigured instance must be an empty object so the merge leaves the live peering address untouched."
  }

  assert {
    condition     = length(output.resource_object["gw_a"].bgp_settings[0].instance_1_bgp_peering_address) == 0
    error_message = "The unconfigured instance must flatten to an empty list."
  }
}

run "mixed_map" {
  command = plan

  variables {
    vpn_gateways = {
      gw_bare = {
        name                = "vpngw-bare"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a"
      }
      gw_bgp = {
        name                = "vpngw-bgp"
        location            = "ukwest"
        resource_group_name = "rg-other"
        virtual_hub_id      = "/subscriptions/11111111-1111-1111-1111-111111111111/resourceGroups/rg-other/providers/Microsoft.Network/virtualHubs/vhub-b"
        tags                = { env = "test" }
        scale_unit          = 2
        bgp_settings = {
          asn         = 65515
          peer_weight = 0
          instance_1_bgp_peering_address = {
            custom_ips = ["169.254.22.1"]
          }
        }
      }
    }
  }

  assert {
    condition     = azapi_resource.this["gw_bgp"].parent_id == "/subscriptions/11111111-1111-1111-1111-111111111111/resourceGroups/rg-other"
    error_message = "parent_id must be derived per gateway, not shared across the map."
  }

  assert {
    condition     = azapi_resource.this["gw_bare"].parent_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
    error_message = "parent_id must be derived per gateway, not shared across the map."
  }

  assert {
    condition     = azapi_resource.this["gw_bare"].body.properties.bgpSettings == null
    error_message = "A gateway without bgp_settings must still emit a null bgpSettings when another gateway in the map has one."
  }

  assert {
    condition     = azapi_resource.this["gw_bgp"].body.properties.bgpSettings.asn == 65515
    error_message = "A gateway with bgp_settings must keep its asn when another gateway in the map has none."
  }

  assert {
    condition     = length(keys(azapi_update_resource.this["gw_bgp"].body.properties.bgpSettings.bgpPeeringAddresses[0])) == 0
    error_message = "Instance 0 must stay an empty object when only instance 1 is configured."
  }

  assert {
    condition     = tolist(azapi_update_resource.this["gw_bgp"].body.properties.bgpSettings.bgpPeeringAddresses[1].customBgpIpAddresses) == tolist(["169.254.22.1"])
    error_message = "Instance 1 must carry its custom_ips when instance 0 is unconfigured."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_bare"].body.properties.bgpSettings)
    error_message = "The bare gateway's merge writer must still omit bgpSettings entirely."
  }

  assert {
    condition     = length(output.resource_object["gw_bare"].bgp_settings) == 0 && length(output.resource_object["gw_bgp"].bgp_settings) == 1
    error_message = "resource_object must carry a per-gateway bgp_settings list of the right length across a mixed map."
  }

  assert {
    condition     = length(output.ip_configuration_ids) == 2
    error_message = "ip_configuration_ids must have an entry for every gateway."
  }
}

run "empty_map" {
  command = plan

  variables {
    vpn_gateways = {}
  }

  assert {
    condition     = length(azapi_resource.this) == 0
    error_message = "An empty vpn_gateways map must create no resources."
  }

  assert {
    condition     = length(azapi_update_resource.this) == 0
    error_message = "An empty vpn_gateways map must create no merge writers."
  }

  assert {
    condition     = length(output.ip_configuration_ids) == 0
    error_message = "An empty vpn_gateways map must produce no ip_configuration_ids."
  }
}
