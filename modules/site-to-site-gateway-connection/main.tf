# Create a site to site vpn connection between a vpn gateway and a vpn site.

data "azapi_resource" "existing_vpn_connection" {
  for_each = {
    for key, value in local.vpn_site_connections : key => value
    if try(value.routing, null) == null
  }

  resource_id      = "${each.value.vpn_gateway_id}/vpnConnections/${each.value.name}"
  type             = var.resource_types.network_vpn_gateways_vpn_connections
  ignore_not_found = true
  response_export_values = [
    "properties.routingConfiguration",
  ]
}

resource "azapi_resource" "this" {
  for_each = local.vpn_site_connections

  name                 = each.value.name
  parent_id            = each.value.vpn_gateway_id
  type                 = var.resource_types.network_vpn_gateways_vpn_connections
  body                 = local.vpn_site_connection_bodies[each.key]
  ignore_body_changes  = length(var.ignore_body_changes.network_vpn_gateways_vpn_connections) > 0 ? var.ignore_body_changes.network_vpn_gateways_vpn_connections : null
  ignore_null_property = true
  replace_triggers_refs = [
    "properties.remoteVpnSite.id",
  ]
  response_export_values = []
  retry                  = var.retry
  sensitive_body         = length(local.vpn_site_connection_shared_keys[each.key]) > 0 ? { properties = { vpnLinkConnections = local.vpn_site_connection_shared_keys[each.key] } } : null

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [local.timeouts]

    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }
}

moved {
  from = azurerm_vpn_gateway_connection.vpn_site_connection
  to   = azapi_resource.this
}
