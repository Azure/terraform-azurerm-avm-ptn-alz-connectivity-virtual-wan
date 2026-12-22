output "resource" {
  description = "Azure ExpressRoute Gateway resource name"
  value       = [for gateway in azapi_resource.this : gateway]
}

output "resource_id" {
  description = "Azure ExpressRoute Gateway resource ID"
  value       = var.expressroute_gateways != null ? [for gateway in azapi_resource.this : gateway.id] : []
}

output "resource_object" {
  description = "Azure ExpressRoute Gateway resource object"
  value = var.expressroute_gateways != null ? {
    for key, gateway in azapi_resource.this : key => {
      id             = gateway.id
      name           = gateway.name
      location       = gateway.location
      resource_group = local.expressroute_gateways[key].resource_group_name
      scale_units    = try(local.expressroute_gateways[key].scale_units, null) != null ? local.expressroute_gateways[key].scale_units : 1
    }
  } : {}
}
