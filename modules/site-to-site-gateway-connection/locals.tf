locals {
  vpn_site_connections = var.vpn_site_connection != null ? var.vpn_site_connection : {}

  vpn_site_connection_existing_routing_configurations = {
    for key, connection in data.azapi_resource.existing_vpn_connection : key => try(connection.output.properties.routingConfiguration, null)
  }
  vpn_site_connection_preserved_routing_configurations = {
    for key, routing_configuration in local.vpn_site_connection_existing_routing_configurations : key => routing_configuration != null ? merge(
      routing_configuration,
      try(routing_configuration.vnetRoutes, null) != null ? {
        vnetRoutes = {
          for property, property_value in routing_configuration.vnetRoutes : property => property_value
          if property != "bgpConnections"
        }
      } : {},
    ) : null
  }

  vpn_link_defaults = {
    bandwidth_mbps                        = 10
    connection_mode                       = "Default"
    protocol                              = "IKEv2"
    route_weight                          = 0
    bgp_enabled                           = false
    ratelimit_enabled                     = false
    local_azure_ip_address_enabled        = false
    policy_based_traffic_selector_enabled = false
  }

  vpn_site_connection_bodies = {
    for key, value in local.vpn_site_connections : key => {
      properties = merge(
        {
          enableInternetSecurity = try(value.internet_security_enabled, null) != null ? value.internet_security_enabled : false
          remoteVpnSite          = { id = value.remote_vpn_site_id }
          vpnLinkConnections = length(try(value.vpn_links, null) != null ? value.vpn_links : []) > 0 ? [
            for link in value.vpn_links : {
              name = link.name
              properties = merge(
                {
                  vpnSiteLink                    = { id = link.vpn_site_link_id }
                  connectionBandwidth            = try(link.bandwidth_mbps, null) != null ? link.bandwidth_mbps : local.vpn_link_defaults.bandwidth_mbps
                  enableBgp                      = try(link.bgp_enabled, null) != null ? link.bgp_enabled : local.vpn_link_defaults.bgp_enabled
                  enableRateLimiting             = try(link.ratelimit_enabled, null) != null ? link.ratelimit_enabled : local.vpn_link_defaults.ratelimit_enabled
                  routingWeight                  = try(link.route_weight, null) != null ? link.route_weight : local.vpn_link_defaults.route_weight
                  useLocalAzureIpAddress         = try(link.local_azure_ip_address_enabled, null) != null ? link.local_azure_ip_address_enabled : local.vpn_link_defaults.local_azure_ip_address_enabled
                  usePolicyBasedTrafficSelectors = try(link.policy_based_traffic_selector_enabled, null) != null ? link.policy_based_traffic_selector_enabled : local.vpn_link_defaults.policy_based_traffic_selector_enabled
                  vpnConnectionProtocolType      = try(link.protocol, null) != null ? link.protocol : local.vpn_link_defaults.protocol
                  vpnLinkConnectionMode          = try(link.connection_mode, null) != null ? link.connection_mode : local.vpn_link_defaults.connection_mode
                  vpnGatewayCustomBgpAddresses = [
                    for custom_bgp_address in(try(link.custom_bgp_addresses, null) != null ? link.custom_bgp_addresses : []) : {
                      customBgpIpAddress = custom_bgp_address.ip_address
                      ipConfigurationId  = custom_bgp_address.ip_configuration_id
                    }
                  ]
                  ipsecPolicies = try(link.ipsec_policy, null) != null ? [
                    {
                      dhGroup             = link.ipsec_policy.dh_group
                      ikeEncryption       = link.ipsec_policy.ike_encryption_algorithm
                      ikeIntegrity        = link.ipsec_policy.ike_integrity_algorithm
                      ipsecEncryption     = link.ipsec_policy.encryption_algorithm
                      ipsecIntegrity      = link.ipsec_policy.integrity_algorithm
                      pfsGroup            = link.ipsec_policy.pfs_group
                      saDataSizeKilobytes = tonumber(link.ipsec_policy.sa_data_size_kb)
                      saLifeTimeSeconds   = tonumber(link.ipsec_policy.sa_lifetime_sec)
                    }
                  ] : null
                },
                try(link.dpd_timeout_seconds, null) != null && try(link.dpd_timeout_seconds, 0) != 0 ? {
                  dpdTimeoutSeconds = link.dpd_timeout_seconds
                } : {},
                length(try(link.egress_nat_rule_ids, null) != null ? link.egress_nat_rule_ids : []) > 0 ? {
                  egressNatRules = [for nat_rule_id in link.egress_nat_rule_ids : { id = nat_rule_id }]
                } : {},
                length(try(link.ingress_nat_rule_ids, null) != null ? link.ingress_nat_rule_ids : []) > 0 ? {
                  ingressNatRules = [for nat_rule_id in link.ingress_nat_rule_ids : { id = nat_rule_id }]
                } : {},
              )
            }
          ] : null
        },
        try(value.routing, null) != null ? {
          routingConfiguration = merge(
            {
              associatedRouteTable = { id = value.routing.associated_route_table }
            },
            try(value.routing.propagated_route_table, null) != null ? {
              propagatedRouteTables = merge(
                {
                  ids = [
                    for route_table_id in(try(value.routing.propagated_route_table.route_table_ids, null) != null ? value.routing.propagated_route_table.route_table_ids : []) : { id = route_table_id }
                  ]
                },
                length(try(value.routing.propagated_route_table.labels, null) != null ? value.routing.propagated_route_table.labels : []) > 0 ? {
                  labels = value.routing.propagated_route_table.labels
                } : {},
              )
            } : {},
          )
          } : (lookup(local.vpn_site_connection_preserved_routing_configurations, key, null) != null ? {
            routingConfiguration = local.vpn_site_connection_preserved_routing_configurations[key]
        } : {}),
        try(value.traffic_selector_policy, null) != null ? {
          trafficSelectorPolicies = [
            {
              localAddressRanges  = value.traffic_selector_policy.local_address_ranges
              remoteAddressRanges = value.traffic_selector_policy.remote_address_ranges
            }
          ]
        } : {},
      )
    }
  }

  vpn_site_connection_keyed_links = {
    for key, value in local.vpn_site_connections : key => [
      for link in(try(value.vpn_links, null) != null ? value.vpn_links : []) : link
      if try(link.shared_key, null) != null && try(link.shared_key, "") != ""
    ]
  }
  vpn_site_connection_shared_keys = {
    for key, links in local.vpn_site_connection_keyed_links : key => [
      for link in links : {
        name       = link.name
        properties = { sharedKey = link.shared_key }
      }
    ]
  }

  timeouts = {
    create = try(var.timeouts.create, null) != null ? var.timeouts.create : "30m"
    read   = try(var.timeouts.read, null) != null ? var.timeouts.read : "5m"
    update = try(var.timeouts.update, null) != null ? var.timeouts.update : "30m"
    delete = try(var.timeouts.delete, null) != null ? var.timeouts.delete : "30m"
  }
}
