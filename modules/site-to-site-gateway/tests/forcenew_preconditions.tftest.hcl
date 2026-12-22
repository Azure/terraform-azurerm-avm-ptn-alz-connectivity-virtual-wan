mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-forcenew"
    }
  }

  mock_resource "azapi_update_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-forcenew"
    }
  }
}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_vpn_gateways = "Microsoft.Network/vpnGateways@2025-07-01"
  }
}

run "adopt" {
  command = apply

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-forcenew"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
        scale_unit          = 2
        bgp_settings = {
          asn         = 65515
          peer_weight = 0
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.1"]
          }
        }
      }
      gw_bare = {
        name                = "vpngw-bare"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
      }
    }
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.virtualHub.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
    error_message = "The applied state body must carry the create-time virtual hub ID."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.bgpSettings.asn == 65515
    error_message = "The applied state body must carry the create-time ASN."
  }

  assert {
    condition     = azapi_resource.this["gw_bare"].body.properties.bgpSettings == null
    error_message = "gw_bare's state body must have a null bgpSettings, or the addition test proves nothing."
  }
}

run "bgp_settings_added_fails" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-forcenew"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
        scale_unit          = 2
        bgp_settings = {
          asn         = 65515
          peer_weight = 0
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.1"]
          }
        }
      }
      gw_bare = {
        name                = "vpngw-bare"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
        bgp_settings = {
          asn         = 65515
          peer_weight = 0
        }
      }
    }
  }

  expect_failures = [azapi_update_resource.this["gw_bare"]]
}

run "virtual_hub_id_change_fails" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-forcenew"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-MOVED"
        scale_unit          = 2
        bgp_settings = {
          asn         = 65515
          peer_weight = 0
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.1"]
          }
        }
      }
    }
  }

  expect_failures = [azapi_update_resource.this["gw_a"]]
}

run "virtual_hub_id_case_only_passes" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-forcenew"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/microsoft.network/virtualHubs/VHUB-ORIGINAL"
        scale_unit          = 2
        bgp_settings = {
          asn         = 65515
          peer_weight = 0
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.1"]
          }
        }
      }
    }
  }

  assert {
    condition     = azapi_update_resource.this["gw_a"].body.properties.vpnGatewayScaleUnit == 2
    error_message = "A case-only difference in virtual_hub_id must not trip the precondition."
  }
}

run "routing_preference_change_fails" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-forcenew"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
        routing_preference  = "Internet"
        scale_unit          = 2
        bgp_settings = {
          asn         = 65515
          peer_weight = 0
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.1"]
          }
        }
      }
    }
  }

  expect_failures = [azapi_update_resource.this["gw_a"]]
}

run "routing_preference_explicit_default_passes" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-forcenew"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
        routing_preference  = "Microsoft Network"
        scale_unit          = 2
        bgp_settings = {
          asn         = 65515
          peer_weight = 0
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.1"]
          }
        }
      }
    }
  }

  assert {
    condition     = azapi_update_resource.this["gw_a"].body.properties.vpnGatewayScaleUnit == 2
    error_message = "Spelling out the AzureRM default routing_preference must not trip the precondition."
  }
}

run "bgp_asn_change_fails" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-forcenew"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
        scale_unit          = 2
        bgp_settings = {
          asn         = 65001
          peer_weight = 0
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.1"]
          }
        }
      }
    }
  }

  expect_failures = [azapi_update_resource.this["gw_a"]]
}

run "bgp_peer_weight_change_fails" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-forcenew"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
        scale_unit          = 2
        bgp_settings = {
          asn         = 65515
          peer_weight = 7
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.1"]
          }
        }
      }
    }
  }

  expect_failures = [azapi_update_resource.this["gw_a"]]
}

run "bgp_settings_removed_passes" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                = "vpngw-forcenew"
        location            = "uksouth"
        resource_group_name = "rg-test"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
        scale_unit          = 2
      }
    }
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.properties.bgpSettings)
    error_message = "Removing bgp_settings must leave the merge body without bgpSettings and must not trip a precondition."
  }
}

run "day2_subset_changes_pass" {
  command = plan

  variables {
    vpn_gateways = {
      gw_a = {
        name                                  = "vpngw-forcenew"
        location                              = "uksouth"
        resource_group_name                   = "rg-test"
        virtual_hub_id                        = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-original"
        scale_unit                            = 10
        bgp_route_translation_for_nat_enabled = true
        tags                                  = { env = "prod" }
        bgp_settings = {
          asn         = 65515
          peer_weight = 0
          instance_0_bgp_peering_address = {
            custom_ips = ["169.254.21.9"]
          }
          instance_1_bgp_peering_address = {
            custom_ips = ["169.254.22.9"]
          }
        }
      }
    }
  }

  assert {
    condition     = azapi_update_resource.this["gw_a"].body.properties.vpnGatewayScaleUnit == 10
    error_message = "A scale_unit change must reach the merge writer without tripping a precondition."
  }

  assert {
    condition     = azapi_update_resource.this["gw_a"].body.properties.enableBgpRouteTranslationForNat == true
    error_message = "A bgp_route_translation_for_nat_enabled change must reach the merge writer without tripping a precondition."
  }

  assert {
    condition     = tolist(azapi_update_resource.this["gw_a"].body.properties.bgpSettings.bgpPeeringAddresses[1].customBgpIpAddresses) == tolist(["169.254.22.9"])
    error_message = "Adding a second custom BGP IP instance must not trip a precondition."
  }
}
