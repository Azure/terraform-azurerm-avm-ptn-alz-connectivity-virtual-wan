output "resource" {
  description = "Azure ExpressRoute Connection resource"
  value       = [for connection in azapi_resource.this : connection]
}

output "resource_id" {
  description = "Azure ExpressRoute Connection resource ID"
  value       = var.er_circuit_connections != null ? [for connection in azapi_resource.this : connection.id] : []
}
