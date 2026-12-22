resource "azapi_resource" "this" {
  for_each = local.vpn_gateways

  location               = each.value.location
  name                   = each.value.name
  parent_id              = local.vpn_gateway_parent_ids[each.key]
  type                   = var.resource_types.network_vpn_gateways
  body                   = local.vpn_gateway_bodies[each.key]
  ignore_body_changes    = length(var.ignore_body_changes.network_vpn_gateways) > 0 ? var.ignore_body_changes.network_vpn_gateways : null
  ignore_null_property   = true
  response_export_values = []
  retry                  = var.retry
  # tflint-ignore: avm_azapi_resource_tags_required // per-instance tags are part of the public API
  tags = try(each.value.tags, {})

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }

  lifecycle {
    ignore_changes = [
      body,
      identity,
      ignore_body_changes,
      ignore_casing,
      ignore_missing_property,
      ignore_null_property,
      ignore_other_items_in_list,
      list_unique_id_property,
      locks,
      response_export_values,
      schema_validation_enabled,
      sensitive_body,
      sensitive_body_version,
      tags,
      type,
      update_headers,
      update_query_parameters,
    ]
  }
}

resource "azapi_update_resource" "this" {
  for_each = local.vpn_gateways

  resource_id            = azapi_resource.this[each.key].id
  type                   = var.resource_types.network_vpn_gateways
  body                   = local.vpn_gateway_update_bodies[each.key]
  response_export_values = []
  retry                  = var.retry

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = timeouts.value.update
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }

  lifecycle {
    precondition {
      condition     = lower(try(azapi_resource.this[each.key].body.properties.virtualHub.id, "")) == lower(try(local.vpn_gateway_bodies[each.key].properties.virtualHub.id, ""))
      error_message = "`vpn_gateways[\"${each.key}\"].virtual_hub_id` cannot change in place. AzureRM marked `virtual_hub_id` ForceNew (vpn_gateway_resource.go L63) and would have REPLACED this resource -- destroying its `properties.connections` with it. If that is what you want, ask for it deliberately with `terraform apply -replace='<module address>.azapi_resource.this[\"${each.key}\"]'` after accounting for every VPN connection on this gateway; otherwise restore the original `virtual_hub_id`."
    }

    precondition {
      condition     = azapi_resource.this[each.key].body.properties.isRoutingPreferenceInternet == local.vpn_gateway_bodies[each.key].properties.isRoutingPreferenceInternet
      error_message = "`vpn_gateways[\"${each.key}\"].routing_preference` cannot change in place. AzureRM marked `routing_preference` ForceNew (vpn_gateway_resource.go L71) and would have REPLACED this resource -- destroying its `properties.connections` with it. If that is what you want, ask for it deliberately with `terraform apply -replace='<module address>.azapi_resource.this[\"${each.key}\"]'` after accounting for every VPN connection on this gateway; otherwise restore the original `routing_preference`."
    }

    precondition {
      condition = (
        try(local.vpn_gateway_bodies[each.key].properties.bgpSettings.asn, null) == null
        || try(azapi_resource.this[each.key].body.properties.bgpSettings.asn, null) == local.vpn_gateway_bodies[each.key].properties.bgpSettings.asn
      )
      error_message = "`vpn_gateways[\"${each.key}\"].bgp_settings.asn` cannot be changed or introduced in place. AzureRM marked `asn` ForceNew (vpn_gateway_resource.go L94) and would have REPLACED this resource -- destroying its `properties.connections` with it. If that is what you want, ask for it deliberately with `terraform apply -replace='<module address>.azapi_resource.this[\"${each.key}\"]'` after accounting for every VPN connection on this gateway; otherwise restore the original `bgp_settings.asn`, or drop the `bgp_settings` block if this gateway was created without one."
    }

    precondition {
      condition = (
        try(local.vpn_gateway_bodies[each.key].properties.bgpSettings.peerWeight, null) == null
        || try(azapi_resource.this[each.key].body.properties.bgpSettings.peerWeight, null) == local.vpn_gateway_bodies[each.key].properties.bgpSettings.peerWeight
      )
      error_message = "`vpn_gateways[\"${each.key}\"].bgp_settings.peer_weight` cannot be changed or introduced in place. AzureRM marked `peer_weight` ForceNew (vpn_gateway_resource.go L100) and would have REPLACED this resource -- destroying its `properties.connections` with it. If that is what you want, ask for it deliberately with `terraform apply -replace='<module address>.azapi_resource.this[\"${each.key}\"]'` after accounting for every VPN connection on this gateway; otherwise restore the original `bgp_settings.peer_weight`, or drop the `bgp_settings` block if this gateway was created without one."
    }
  }
}

resource "azapi_resource_action" "tags" {
  for_each = local.vpn_gateways

  method      = "PUT"
  resource_id = "${azapi_resource.this[each.key].id}/providers/Microsoft.Resources/tags/default"
  type        = "Microsoft.Resources/tags@2021-04-01"
  body = {
    properties = {
      tags = try(each.value.tags, null) != null ? each.value.tags : {}
    }
  }
  response_export_values = []
  retry                  = var.retry

  depends_on = [azapi_update_resource.this]
}

moved {
  from = azurerm_vpn_gateway.vpn_gateway
  to   = azapi_resource.this
}
