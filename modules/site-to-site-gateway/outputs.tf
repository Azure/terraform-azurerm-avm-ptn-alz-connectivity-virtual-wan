locals {
  vpn_gateway_ip_configuration_ids = {
    for key, gateway in azapi_resource.this : key => ["Instance0", "Instance1"]
  }

  vpn_gateway_bgp_settings = {
    for key, value in local.vpn_gateways : key => [
      for settings in(try(value.bgp_settings, null) != null ? [value.bgp_settings] : []) : {
        asn                 = settings.asn
        peer_weight         = settings.peer_weight
        bgp_peering_address = null
        instance_0_bgp_peering_address = [
          for address in(try(settings.instance_0_bgp_peering_address, null) != null ? [settings.instance_0_bgp_peering_address] : []) : {
            custom_ips          = address.custom_ips
            ip_configuration_id = local.vpn_gateway_ip_configuration_ids[key][0]
            default_ips         = null
            tunnel_ips          = null
          }
        ]
        instance_1_bgp_peering_address = [
          for address in(try(settings.instance_1_bgp_peering_address, null) != null ? [settings.instance_1_bgp_peering_address] : []) : {
            custom_ips          = address.custom_ips
            ip_configuration_id = local.vpn_gateway_ip_configuration_ids[key][1]
            default_ips         = null
            tunnel_ips          = null
          }
        ]
      }
    ]
  }
}

output "bgp_settings" {
  description = "Azure VPN Gateway object"
  value       = var.vpn_gateways != null ? [for key, gateway in azapi_resource.this : local.vpn_gateway_bgp_settings[key]] : null
}

output "id" {
  description = "Azure VPN Gateway ID"
  value       = var.vpn_gateways != null ? [for gateway in azapi_resource.this : gateway.id] : null
}

output "ip_configuration_ids" {
  description = "Azure VPN Gateway BGP Peering Address IP Configuration ID"
  value       = var.vpn_gateways != null ? local.vpn_gateway_ip_configuration_ids : null
}

output "resource" {
  description = "Azure VPN Gateway"
  value       = var.vpn_gateways == null ? null : [for gateway in azapi_resource.this : gateway]
}

output "resource_id" {
  description = "Azure VPN Gateway ID"
  value       = var.vpn_gateways != null ? [for gateway in azapi_resource.this : gateway.id] : null
}

output "resource_object" {
  description = "Azure VPN Gateway object"
  value = var.vpn_gateways != null ? { for key, gateway in azapi_resource.this : key => {
    id           = gateway.id
    name         = gateway.name
    bgp_settings = local.vpn_gateway_bgp_settings[key]
  } } : null
}

output "vpn_gateway_id" {
  description = "Azure VPN Gateway resource ID"
  value       = var.vpn_gateways != null ? [for gateway in azapi_resource.this : gateway.id] : null
}

output "vpn_gateway_name" {
  description = "Azure VPN Gateway resource name"
  value       = var.vpn_gateways != null ? [for gateway in azapi_resource.this : gateway.name] : null
}
