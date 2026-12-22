locals {
  vpn_site_links = {
    for key, value in local.vpn_sites : key => [
      for link in(value.links != null ? value.links : []) : {
        id            = "${azapi_resource.this[key].id}/vpnSiteLinks/${link.name}"
        name          = link.name
        bgp           = try(link.bgp, null) != null ? [{ asn = link.bgp.asn, peering_address = link.bgp.peering_address }] : []
        fqdn          = try(link.fqdn, null)
        ip_address    = try(link.ip_address, null)
        provider_name = try(link.provider_name, null)
        speed_in_mbps = try(link.speed_in_mbps, null)
      }
    ]
  }
}

output "links" {
  description = "Azure VPN Site links"
  value       = var.vpn_sites != null ? local.vpn_site_links : {}
}

output "resource" {
  description = "Azure VPN Site resource"
  value       = var.vpn_sites != null ? { for k, v in azapi_resource.this : k => v } : {}
}

output "resource_id" {
  description = "Azure VPN Site ID"
  value       = var.vpn_sites != null ? { for k, v in azapi_resource.this : k => v.id } : {}
}

output "resource_object" {
  description = "Azure VPN Site object"
  value = var.vpn_sites != null ? { for k, v in azapi_resource.this : k => {
    location       = v.location
    name           = v.name
    id             = v.id
    resource_group = local.vpn_sites[k].resource_group_name
    virtual_wan_id = local.vpn_sites[k].virtual_wan_id
    address_cidrs  = try(local.vpn_sites[k].address_cidrs, null)
    device_model   = try(local.vpn_sites[k].device_model, null)
    device_vendor  = try(local.vpn_sites[k].device_vendor, null)
    tags           = try(v.tags, {})
    links          = local.vpn_site_links[k]
    o365_policy    = try(local.vpn_sites[k].o365_policy, null) != null ? [local.vpn_sites[k].o365_policy] : []
  } } : {}
}

output "vpn_site_name" {
  description = "Azure VPN Site names"
  value       = var.vpn_sites != null ? keys(azapi_resource.this) : []
}
