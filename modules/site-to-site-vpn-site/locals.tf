locals {
  vpn_sites = var.vpn_sites != null ? var.vpn_sites : {}

  vpn_site_parent_ids = {
    for key, value in local.vpn_sites :
    key => format("/subscriptions/%s/resourceGroups/%s", split("/", value.virtual_wan_id)[2], value.resource_group_name)
  }

  vpn_site_bodies = {
    for key, value in local.vpn_sites : key => {
      properties = merge(
        {
          virtualWan = { id = value.virtual_wan_id }
          vpnSiteLinks = [
            for link in(value.links != null ? value.links : []) : {
              name = link.name
              properties = merge(
                {
                  linkProperties = {
                    linkProviderName = try(link.provider_name, null)
                    linkSpeedInMbps  = try(link.speed_in_mbps, null) != null ? link.speed_in_mbps : 0
                  }
                  ipAddress = try(link.ip_address, null)
                  fqdn      = try(link.fqdn, null)
                },
                try(link.bgp, null) != null ? {
                  bgpProperties = {
                    asn               = link.bgp.asn
                    bgpPeeringAddress = link.bgp.peering_address
                  }
                } : {},
              )
            }
          ]
        },
        length(try(value.address_cidrs, null) != null ? value.address_cidrs : []) > 0 ? {
          addressSpace = { addressPrefixes = value.address_cidrs }
        } : {},
        try(value.device_vendor, null) != null || try(value.device_model, null) != null ? {
          deviceProperties = {
            deviceVendor = try(value.device_vendor, null)
            deviceModel  = try(value.device_model, null)
          }
        } : {},
        try(value.o365_policy, null) != null ? {
          o365Policy = {
            breakOutCategories = {
              allow    = try(value.o365_policy.traffic_category.allow_endpoint_enabled, null) != null ? value.o365_policy.traffic_category.allow_endpoint_enabled : false
              default  = try(value.o365_policy.traffic_category.default_endpoint_enabled, null) != null ? value.o365_policy.traffic_category.default_endpoint_enabled : false
              optimize = try(value.o365_policy.traffic_category.optimize_endpoint_enabled, null) != null ? value.o365_policy.traffic_category.optimize_endpoint_enabled : false
            }
          }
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
