mock_provider "azapi" {}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_vpn_gateways_vpn_connections = "Microsoft.Network/vpnGateways/vpnConnections@2025-07-01"
  }
}

run "all_optionals_null" {
  command = plan

  variables {
    vpn_site_connection = {
      conn_a = {
        name               = "conn-null"
        remote_vpn_site_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/vpnsite-test"
        vpn_gateway_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-test"
        vpn_links = [
          {
            name             = "linkconn-a"
            vpn_site_link_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/vpnsite-test/vpnSiteLinks/link-a"
          }
        ]
      }
    }
  }

  assert {
    condition     = !can(azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.egressNatRules)
    error_message = "egressNatRules must be absent when egress_nat_rule_ids is null. This is the observed apply failure."
  }

  assert {
    condition     = !can(azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.ingressNatRules)
    error_message = "ingressNatRules must be absent when ingress_nat_rule_ids is null. This is the observed apply failure."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.connectionBandwidth == 10
    error_message = "connectionBandwidth must reproduce AzureRM's schema default 10."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.vpnConnectionProtocolType == "IKEv2"
    error_message = "vpnConnectionProtocolType must reproduce AzureRM's schema default IKEv2."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.vpnLinkConnectionMode == "Default"
    error_message = "vpnLinkConnectionMode must reproduce AzureRM's schema default \"Default\"."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.routingWeight == 0 && azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.enableBgp == false && azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.enableRateLimiting == false && azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.useLocalAzureIpAddress == false && azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.usePolicyBasedTrafficSelectors == false
    error_message = "Every remaining AzureRM schema default must be reproduced on the link."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.enableInternetSecurity == false
    error_message = "enableInternetSecurity must reproduce AzureRM's schema default false."
  }

  assert {
    condition     = can(azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.vpnGatewayCustomBgpAddresses) && length(azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.vpnGatewayCustomBgpAddresses) == 0
    error_message = "vpnGatewayCustomBgpAddresses must be an empty list, not absent: the AzureRM expander never returned nil."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.ipsecPolicies == null
    error_message = "ipsecPolicies must be null (and so pruned) when ipsec_policy is unset."
  }

  assert {
    condition     = !can(azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.dpdTimeoutSeconds)
    error_message = "dpdTimeoutSeconds must be absent when unset: AzureRM guarded it on != 0 and the schema has no default."
  }

  assert {
    condition     = !can(azapi_resource.this["conn_a"].body.properties.routingConfiguration)
    error_message = "routingConfiguration must be absent when routing is null."
  }

  assert {
    condition     = !can(azapi_resource.this["conn_a"].body.properties.trafficSelectorPolicies)
    error_message = "trafficSelectorPolicies must be absent when traffic_selector_policy is null."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].sensitive_body_version == null
    error_message = "sensitive_body_version must be null on every plan this module produces. There is no input that can set it, and null is what keeps azapi's private-state hash alive."
  }
}

run "all_optionals_set" {
  command = plan

  variables {
    vpn_site_connection = {
      conn_a = {
        name                      = "conn-full"
        remote_vpn_site_id        = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/vpnsite-test"
        vpn_gateway_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-test"
        internet_security_enabled = true
        vpn_links = [
          {
            name                                  = "linkconn-a"
            vpn_site_link_id                      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/vpnsite-test/vpnSiteLinks/link-a"
            egress_nat_rule_ids                   = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-test/natRules/egress-a"]
            ingress_nat_rule_ids                  = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-test/natRules/ingress-a"]
            bandwidth_mbps                        = 200
            bgp_enabled                           = true
            connection_mode                       = "InitiatorOnly"
            dpd_timeout_seconds                   = 45
            protocol                              = "IKEv1"
            ratelimit_enabled                     = true
            route_weight                          = 5
            local_azure_ip_address_enabled        = true
            policy_based_traffic_selector_enabled = true
            shared_key                            = "placeholder-not-a-secret"
            ipsec_policy = {
              dh_group                 = "DHGroup14"
              ike_encryption_algorithm = "AES256"
              ike_integrity_algorithm  = "SHA256"
              encryption_algorithm     = "AES256"
              integrity_algorithm      = "SHA256"
              pfs_group                = "PFS14"
              sa_data_size_kb          = "102400000"
              sa_lifetime_sec          = "27000"
            }
            custom_bgp_addresses = [
              {
                ip_address          = "169.254.21.1"
                ip_configuration_id = "Instance0"
              }
            ]
          },
          {
            name             = "linkconn-b"
            vpn_site_link_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/vpnsite-test/vpnSiteLinks/link-b"
          }
        ]
        routing = {
          associated_route_table = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/hubRouteTables/defaultRouteTable"
          propagated_route_table = {
            route_table_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/hubRouteTables/noneRouteTable"]
            labels          = ["default"]
          }
        }
        traffic_selector_policy = {
          local_address_ranges  = ["10.0.0.0/24"]
          remote_address_ranges = ["192.168.0.0/24"]
        }
      }
    }
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.egressNatRules[0].id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-test/natRules/egress-a"
    error_message = "egressNatRules must wrap each NAT rule ID in a SubResource object."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.dpdTimeoutSeconds == 45
    error_message = "dpdTimeoutSeconds must be emitted when set to a non-zero value."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.ipsecPolicies[0].saDataSizeKilobytes == 102400000
    error_message = "saDataSizeKilobytes must be converted from the module's string input to a number."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.vpnLinkConnections[0].properties.vpnGatewayCustomBgpAddresses[0].customBgpIpAddress == "169.254.21.1"
    error_message = "vpnGatewayCustomBgpAddresses must carry the configured custom BGP addresses."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.routingConfiguration.propagatedRouteTables.ids[0].id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/hubRouteTables/noneRouteTable"
    error_message = "propagatedRouteTables.ids must wrap each route table ID in a SubResource object."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.trafficSelectorPolicies[0].localAddressRanges == tolist(["10.0.0.0/24"])
    error_message = "trafficSelectorPolicies must carry the configured ranges."
  }

  assert {
    condition     = !can(azapi_resource.this["conn_a"].body.properties.routingConfiguration.inboundRouteMap) && !can(azapi_resource.this["conn_a"].body.properties.routingConfiguration.outboundRouteMap)
    error_message = "the inbound/outbound route map drop is deliberate parity with the pre-migration module. Changing it is a behaviour change for live connections and needs its own decision, not a drive-by fix."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].sensitive_body_version == null
    error_message = "sensitive_body_version must be null on every plan this module produces, whatever the links carry. No input may set it, and no local may derive it."
  }

  assert {
    condition     = length(azapi_resource.this["conn_a"].body.properties.vpnLinkConnections) == 2
    error_message = "Both configured links must appear in the body."
  }
}

run "empty_map" {
  command = plan

  variables {
    vpn_site_connection = {}
  }

  assert {
    condition     = length(azapi_resource.this) == 0
    error_message = "An empty vpn_site_connection map must create no resources."
  }
}
