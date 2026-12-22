resource "azapi_resource" "bgp_connection" {
  for_each = var.bgp_connections

  name                 = each.value.name
  parent_id            = module.virtual_hubs.resource_object[each.value.virtual_hub_key].id
  type                 = var.resource_types.network_virtual_hubs_bgp_connections
  body                 = local.bgp_connection_bodies[each.key]
  ignore_body_changes  = length(var.ignore_body_changes.network_virtual_hubs_bgp_connections) > 0 ? var.ignore_body_changes.network_virtual_hubs_bgp_connections : null
  ignore_null_property = true
  replace_triggers_refs = [
    "properties.hubVirtualNetworkConnection.id",
    "properties.peerAsn",
    "properties.peerIp",
  ]
  response_export_values = []
  retry                  = local.retry

  timeouts {
    create = local.timeouts.network_virtual_hubs_bgp_connections.create
    delete = local.timeouts.network_virtual_hubs_bgp_connections.delete
    read   = local.timeouts.network_virtual_hubs_bgp_connections.read
    update = local.timeouts.network_virtual_hubs_bgp_connections.update
  }
}

moved {
  from = azurerm_virtual_hub_bgp_connection.bgp_connection
  to   = azapi_resource.bgp_connection
}
