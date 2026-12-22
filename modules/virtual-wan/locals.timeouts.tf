locals {
  timeouts = {
    resources_resource_groups = {
      create = try(var.timeouts.create, null) != null ? var.timeouts.create : "90m"
      read   = try(var.timeouts.read, null) != null ? var.timeouts.read : "5m"
      update = try(var.timeouts.update, null) != null ? var.timeouts.update : "90m"
      delete = try(var.timeouts.delete, null) != null ? var.timeouts.delete : "90m"
    }
    network_virtual_wans = {
      create = try(var.timeouts.create, null) != null ? var.timeouts.create : "30m"
      read   = try(var.timeouts.read, null) != null ? var.timeouts.read : "5m"
      update = try(var.timeouts.update, null) != null ? var.timeouts.update : "30m"
      delete = try(var.timeouts.delete, null) != null ? var.timeouts.delete : "30m"
    }
    network_virtual_hubs_hub_route_tables = {
      create = try(var.timeouts.create, null) != null ? var.timeouts.create : "30m"
      read   = try(var.timeouts.read, null) != null ? var.timeouts.read : "5m"
      update = try(var.timeouts.update, null) != null ? var.timeouts.update : "30m"
      delete = try(var.timeouts.delete, null) != null ? var.timeouts.delete : "30m"
    }
    network_virtual_hubs_bgp_connections = {
      create = try(var.timeouts.create, null) != null ? var.timeouts.create : "30m"
      read   = try(var.timeouts.read, null) != null ? var.timeouts.read : "5m"
      update = try(var.timeouts.update, null) != null ? var.timeouts.update : "30m"
      delete = try(var.timeouts.delete, null) != null ? var.timeouts.delete : "30m"
    }
    network_virtual_hubs_routing_intent = {
      create = try(var.timeouts.create, null) != null ? var.timeouts.create : "30m"
      read   = try(var.timeouts.read, null) != null ? var.timeouts.read : "5m"
      update = try(var.timeouts.update, null) != null ? var.timeouts.update : "30m"
      delete = try(var.timeouts.delete, null) != null ? var.timeouts.delete : "30m"
    }
    network_vpn_server_configurations = {
      create = try(var.timeouts.create, null) != null ? var.timeouts.create : "90m"
      read   = try(var.timeouts.read, null) != null ? var.timeouts.read : "5m"
      update = try(var.timeouts.update, null) != null ? var.timeouts.update : "90m"
      delete = try(var.timeouts.delete, null) != null ? var.timeouts.delete : "90m"
    }
    network_p2s_vpn_gateways = {
      create = try(var.timeouts.create, null) != null ? var.timeouts.create : "90m"
      read   = try(var.timeouts.read, null) != null ? var.timeouts.read : "5m"
      update = try(var.timeouts.update, null) != null ? var.timeouts.update : "90m"
      delete = try(var.timeouts.delete, null) != null ? var.timeouts.delete : "90m"
    }
  }
}
