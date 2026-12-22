output "default_route_table_id" {
  description = "Default Hub Route Table ID for each Virtual Hub, constructed from the hub's own resource ID so that it stays known at plan time."
  value       = { for key, hub in azapi_resource.this : key => "${hub.id}/hubRouteTables/defaultRouteTable" }
}

output "location" {
  description = "Virtual Hub Location"
  value       = { for key, hub in azapi_resource.this : key => hub.location }
}

output "resource" {
  description = "Virtual Hub"
  value = {
    for key, hub in azapi_resource.this : key => {
      id             = hub.id
      name           = hub.name
      location       = hub.location
      parent_id      = hub.parent_id
      type           = hub.type
      tags           = hub.tags
      resource_group = var.virtual_hubs[key].resource_group_name
      sku            = var.virtual_hubs[key].sku
    }
  }
}

output "resource_group_name" {
  description = "Resource Group Name"
  value       = { for key, hub in var.virtual_hubs : key => hub.resource_group_name }
}

output "resource_id" {
  description = "Virtual Hub ID"
  value       = { for key, hub in azapi_resource.this : key => hub.id }
}

output "resource_ids" {
  description = "Virtual Hub IDs"
  value       = { for key, hub in azapi_resource.this : key => hub.id }
}

output "resource_names" {
  description = "Virtual Hub Names"
  value       = { for key, hub in azapi_resource.this : key => hub.name }
}

output "resource_object" {
  description = "Virtual Hub Object"
  value = {
    for key, hub in azapi_resource.this : key => {
      id             = hub.id
      name           = hub.name
      location       = hub.location
      resource_group = var.virtual_hubs[key].resource_group_name
      sku            = var.virtual_hubs[key].sku
      tags           = hub.tags
    }
  }
}
