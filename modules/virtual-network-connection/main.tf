data "azapi_resource_list" "virtual_network_connections" {
  for_each = local.virtual_network_connections

  parent_id              = each.value.virtual_hub_id
  type                   = var.resource_types.network_virtual_hubs_hub_virtual_network_connections
  response_export_values = ["value"]
  retry                  = var.retry
}

resource "azapi_resource" "this" {
  for_each = local.virtual_network_connections

  name                 = each.value.name
  parent_id            = each.value.virtual_hub_id
  type                 = var.resource_types.network_virtual_hubs_hub_virtual_network_connections
  body                 = local.virtual_network_connection_bodies[each.key]
  ignore_body_changes  = length(var.ignore_body_changes.network_virtual_hubs_hub_virtual_network_connections) > 0 ? var.ignore_body_changes.network_virtual_hubs_hub_virtual_network_connections : null
  ignore_null_property = true
  replace_triggers_refs = [
    "properties.remoteVirtualNetwork.id",
  ]
  response_export_values = []
  retry                  = var.retry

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
  from = azurerm_virtual_hub_connection.hub_connection
  to   = azapi_resource.this
}
