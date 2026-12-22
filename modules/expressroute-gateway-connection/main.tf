# Create the Express Route Connection

resource "azapi_resource" "this" {
  for_each = local.er_circuit_connections

  name                 = each.value.name
  parent_id            = each.value.express_route_gateway_id
  type                 = var.resource_types.network_express_route_gateways_express_route_connections
  body                 = local.er_circuit_connection_bodies[each.key]
  ignore_body_changes  = length(var.ignore_body_changes.network_express_route_gateways_express_route_connections) > 0 ? var.ignore_body_changes.network_express_route_gateways_express_route_connections : null
  ignore_null_property = true
  replace_triggers_refs = [
    "properties.expressRouteCircuitPeering.id",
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
  from = azurerm_express_route_connection.er_connection
  to   = azapi_resource.this
}
