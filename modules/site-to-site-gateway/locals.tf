locals {
  vpn_gateways = var.vpn_gateways != null ? var.vpn_gateways : {}

  vpn_gateway_parent_ids = {
    for key, value in local.vpn_gateways :
    key => format("/subscriptions/%s/resourceGroups/%s", split("/", value.virtual_hub_id)[2], value.resource_group_name)
  }

  vpn_gateway_bodies = {
    for key, value in local.vpn_gateways : key => {
      properties = {
        enableBgpRouteTranslationForNat = try(value.bgp_route_translation_for_nat_enabled, null) != null ? value.bgp_route_translation_for_nat_enabled : false
        bgpSettings = try(value.bgp_settings, null) != null ? {
          asn        = value.bgp_settings.asn
          peerWeight = value.bgp_settings.peer_weight
        } : null
        virtualHub                  = { id = value.virtual_hub_id }
        vpnGatewayScaleUnit         = try(value.scale_unit, null) != null ? value.scale_unit : 1
        isRoutingPreferenceInternet = (try(value.routing_preference, null) != null ? value.routing_preference : "Microsoft Network") == "Internet"
      }
    }
  }

  vpn_gateway_bgp_peering_addresses = {
    for key, value in local.vpn_gateways : key => [
      merge({}, [
        for address in(try(value.bgp_settings.instance_0_bgp_peering_address, null) != null ? [value.bgp_settings.instance_0_bgp_peering_address] : []) :
        { customBgpIpAddresses = address.custom_ips }
      ]...),
      merge({}, [
        for address in(try(value.bgp_settings.instance_1_bgp_peering_address, null) != null ? [value.bgp_settings.instance_1_bgp_peering_address] : []) :
        { customBgpIpAddresses = address.custom_ips }
      ]...),
    ]
  }

  vpn_gateway_bgp_peering_addresses_configured = {
    for key, value in local.vpn_gateways :
    key => try(value.bgp_settings.instance_0_bgp_peering_address, null) != null || try(value.bgp_settings.instance_1_bgp_peering_address, null) != null
  }

  vpn_gateway_update_bodies = {
    for key, value in local.vpn_gateways : key => {
      properties = merge(
        {
          vpnGatewayScaleUnit             = try(value.scale_unit, null) != null ? value.scale_unit : 1
          enableBgpRouteTranslationForNat = try(value.bgp_route_translation_for_nat_enabled, null) != null ? value.bgp_route_translation_for_nat_enabled : false
        },
        local.vpn_gateway_bgp_peering_addresses_configured[key] ? {
          bgpSettings = { bgpPeeringAddresses = local.vpn_gateway_bgp_peering_addresses[key] }
        } : {},
      )
    }
  }

  # tflint-ignore: terraform_unused_declarations // documents the ignore_changes list below
  full_writer_ignored_attributes = [
    "body",
    "identity",
    "ignore_body_changes",
    "ignore_casing",
    "ignore_missing_property",
    "ignore_null_property",
    "ignore_other_items_in_list",
    "list_unique_id_property",
    "locks",
    "response_export_values",
    "schema_validation_enabled",
    "sensitive_body",
    "sensitive_body_version",
    "tags",
    "type",
    "update_headers",
    "update_query_parameters",
  ]
}
