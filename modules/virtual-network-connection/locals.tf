locals {
  virtual_network_connections = var.virtual_network_connections != null ? var.virtual_network_connections : {}

  virtual_network_connection_existing_properties = {
    for key, value in local.virtual_network_connections : key => merge([
      for connection in data.azapi_resource_list.virtual_network_connections[key].output.value : merge(
        {
          for property in ["routingConfiguration", "allowHubToRemoteVnetTransit", "allowRemoteVnetToUseHubVnetGateways"] :
          property => connection.properties[property]
          if try(connection.properties[property], null) != null
        },
        try(connection.properties.routingConfiguration.vnetRoutes, null) != null ? {
          routingConfiguration = merge(connection.properties.routingConfiguration, {
            vnetRoutes = {
              for property, route_value in connection.properties.routingConfiguration.vnetRoutes :
              property => route_value if property != "bgpConnections"
            }
          })
        } : {},
      )
      if lower(connection.name) == lower(value.name) &&
      lower(connection.properties.remoteVirtualNetwork.id) == lower(value.remote_virtual_network_id)
    ]...)
  }

  virtual_network_connection_bodies = {
    for key, value in local.virtual_network_connections : key => {
      properties = merge(
        local.virtual_network_connection_existing_properties[key],
        {
          remoteVirtualNetwork   = { id = value.remote_virtual_network_id }
          enableInternetSecurity = value.internet_security_enabled
        },
        try(value.routing, null) != null ? {
          routingConfiguration = merge(
            {
              vnetRoutes = merge(
                {
                  staticRoutesConfig = {
                    propagateStaticRoutes          = true
                    vnetLocalRouteOverrideCriteria = "Contains"
                  }
                },
                try(value.routing.static_vnet_route, null) != null ? {
                  staticRoutes = [
                    {
                      name             = try(value.routing.static_vnet_route.name, null)
                      addressPrefixes  = try(value.routing.static_vnet_route.address_prefixes, null)
                      nextHopIpAddress = try(value.routing.static_vnet_route.next_hop_ip_address, null)
                    }
                  ]
                } : {},
              )
            },
            try(value.routing.associated_route_table_id, null) != null && try(value.routing.associated_route_table_id, "") != "" ? {
              associatedRouteTable = { id = value.routing.associated_route_table_id }
            } : {},
            try(value.routing.propagated_route_table, null) != null ? {
              propagatedRouteTables = {
                labels = length(try(value.routing.propagated_route_table.labels, null) != null ? value.routing.propagated_route_table.labels : []) > 0 ? value.routing.propagated_route_table.labels : null
                ids = length(try(value.routing.propagated_route_table.route_table_ids, null) != null ? value.routing.propagated_route_table.route_table_ids : []) > 0 ? [
                  for route_table_id in value.routing.propagated_route_table.route_table_ids : { id = route_table_id }
                ] : null
              }
            } : {},
          )
        } : {},
      )
    }
  }
}

locals {
  timeouts = {
    create = try(var.timeouts.create, null) != null ? var.timeouts.create : "60m"
    read   = try(var.timeouts.read, null) != null ? var.timeouts.read : "5m"
    update = try(var.timeouts.update, null) != null ? var.timeouts.update : "60m"
    delete = try(var.timeouts.delete, null) != null ? var.timeouts.delete : "60m"
  }
}
