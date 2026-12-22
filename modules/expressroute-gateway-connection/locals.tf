locals {
  er_circuit_connections = var.er_circuit_connections != null ? var.er_circuit_connections : {}

  er_connection_defaults = {
    enable_internet_security             = false
    express_route_gateway_bypass_enabled = false
    routing_weight                       = 0
  }

  er_circuit_connection_bodies = {
    for key, value in local.er_circuit_connections : key => {
      properties = merge(
        {
          expressRouteCircuitPeering = { id = value.express_route_circuit_peering_id }
          enableInternetSecurity     = try(value.enable_internet_security, null) != null ? value.enable_internet_security : local.er_connection_defaults.enable_internet_security
          routingWeight              = try(value.routing_weight, null) != null ? value.routing_weight : local.er_connection_defaults.routing_weight

          expressRouteGatewayBypass = local.er_connection_defaults.express_route_gateway_bypass_enabled

          routingConfiguration = {
            associatedRouteTable = try(value.routing.associated_route_table_id, null) != null ? { id = value.routing.associated_route_table_id } : null

            inboundRouteMap  = try(value.routing.inbound_route_map_id, null) != null && try(value.routing.inbound_route_map_id, "") != "" ? { id = value.routing.inbound_route_map_id } : null
            outboundRouteMap = try(value.routing.outbound_route_map_id, null) != null && try(value.routing.outbound_route_map_id, "") != "" ? { id = value.routing.outbound_route_map_id } : null

            propagatedRouteTables = try(value.routing.propagated_route_table, null) == null ? null : {
              labels = length(try(value.routing.propagated_route_table.labels, null) != null ? value.routing.propagated_route_table.labels : []) > 0 ? value.routing.propagated_route_table.labels : null
              ids = length(try(value.routing.propagated_route_table.route_table_ids, null) != null ? value.routing.propagated_route_table.route_table_ids : []) > 0 ? [
                for route_table_id in value.routing.propagated_route_table.route_table_ids : { id = route_table_id }
              ] : null
            }
          }
        },
        try(value.authorization_key, null) != null && try(value.authorization_key, "") != "" ? {
          authorizationKey = value.authorization_key
        } : {},
      )
    }
  }
}

locals {
  timeouts = {
    create = try(var.timeouts.create, null) != null ? var.timeouts.create : "30m"
    read   = try(var.timeouts.read, null) != null ? var.timeouts.read : "5m"
    update = try(var.timeouts.update, null) != null ? var.timeouts.update : "30m"
    delete = try(var.timeouts.delete, null) != null ? var.timeouts.delete : "30m"
  }
}
