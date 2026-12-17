output "managed_network_security_group_resource_ids" {
  description = "Resource IDs of NSGs created by the Virtual WAN module."
  value       = module.test.network_security_group_resource_ids
}

output "workload_network_security_group_resource_id" {
  description = "Resource ID of the caller-managed workload NSG."
  value       = module.workload_nsg.resource_id
}

output "sidecar_virtual_network_resource_ids" {
  description = "Resource IDs of the sidecar virtual networks."
  value       = module.test.sidecar_virtual_network_resource_ids
}
