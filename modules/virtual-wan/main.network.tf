# Virtual network connection from virtual hub
# Create a hub connection
module "virtual_network_connections" {
  source = "../virtual-network-connection"

  enable_telemetry    = var.enable_telemetry
  ignore_body_changes = var.ignore_body_changes.network_virtual_hubs_hub_virtual_network_connections
  location            = var.location
  resource_types      = var.resource_types.network_virtual_hubs_hub_virtual_network_connections
  retry               = var.retry
  timeouts            = var.timeouts
  virtual_network_connections = {
    for key, vnet_conn in var.virtual_network_connections : key => {
      name                      = vnet_conn.name
      virtual_hub_id            = module.virtual_hubs.resource_id[vnet_conn.virtual_hub_key]
      remote_virtual_network_id = vnet_conn.remote_virtual_network_id
      internet_security_enabled = lookup(vnet_conn, "internet_security_enabled", false)
      routing = lookup(vnet_conn, "routing", null) == null ? null : {
        associated_route_table_id = vnet_conn.routing.associated_route_table_id
        propagated_route_table = lookup(vnet_conn.routing, "propagated_route_table", null) == null ? null : {
          route_table_ids = lookup(vnet_conn.routing.propagated_route_table, "route_table_ids", [])
          labels          = lookup(vnet_conn.routing.propagated_route_table, "labels", [])
        }
        static_vnet_route = lookup(vnet_conn.routing, "static_vnet_route", null) == null ? null : {
          name                = lookup(vnet_conn.routing.static_vnet_route, "name", null)
          address_prefixes    = lookup(vnet_conn.routing.static_vnet_route, "address_prefixes", [])
          next_hop_ip_address = lookup(vnet_conn.routing.static_vnet_route, "next_hop_ip_address", null)
        }
      }
    }
  }
}

# Routing intent
resource "azapi_resource" "routing_intent" {
  for_each = local.routing_intents != null ? local.routing_intents : {}

  name      = each.value.name
  parent_id = module.virtual_hubs.resource_object[each.value.virtual_hub_key].id
  type      = var.resource_types.network_virtual_hubs_routing_intent
  body = {
    properties = {
      routingPolicies = [
        for routing_policy in each.value.routing_policies : {
          destinations = routing_policy.destinations
          name         = routing_policy.name
          nextHop      = module.firewalls.resource_object[routing_policy.next_hop_firewall_key].id
        }
      ]
    }
  }
  ignore_body_changes    = length(var.ignore_body_changes.network_virtual_hubs_routing_intent) > 0 ? var.ignore_body_changes.network_virtual_hubs_routing_intent : null
  ignore_null_property   = true
  response_export_values = []
  retry                  = local.retry

  timeouts {
    create = local.timeouts.network_virtual_hubs_routing_intent.create
    delete = local.timeouts.network_virtual_hubs_routing_intent.delete
    read   = local.timeouts.network_virtual_hubs_routing_intent.read
    update = local.timeouts.network_virtual_hubs_routing_intent.update
  }
}

moved {
  from = azurerm_virtual_hub_routing_intent.routing_intent
  to   = azapi_resource.routing_intent
}
