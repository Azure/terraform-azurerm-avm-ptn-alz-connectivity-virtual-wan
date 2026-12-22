mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_id = "00000000-0000-0000-0000-000000000000"
      tenant_id       = "11111111-1111-1111-1111-111111111111"
    }
  }

  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnServerConfigurations/mock"
    }
  }
}

mock_provider "random" {}

variables {
  enable_telemetry    = false
  location            = "eastus"
  resource_group_name = "rg-test"
  virtual_wan_name    = "vwan-test"
  virtual_hubs = {
    hub_a = {
      name                = "vhub-a"
      location            = "eastus"
      resource_group_name = "rg-test"
      address_prefix      = "10.0.0.0/23"
    }
  }
}

run "tag_writer_exists_per_vpn_server_configuration" {
  command = plan

  variables {
    p2s_gateway_vpn_server_configurations = {
      cfg_tagged = {
        name                     = "vpnsc-tagged"
        virtual_hub_key          = "hub_a"
        vpn_authentication_types = ["Certificate"]
        tags                     = { env = "test", owner = "alz" }
      }
      cfg_bare = {
        name                     = "vpnsc-bare"
        virtual_hub_key          = "hub_a"
        vpn_authentication_types = ["Certificate"]
      }
    }
    p2s_gateways = {}
  }

  assert {
    condition     = sort(keys(azapi_resource_action.p2s_gateway_vpn_server_configuration_tags)) == sort(keys(azapi_resource.p2s_gateway_vpn_server_configuration))
    error_message = "There must be exactly one tag writer per VPN server configuration, keyed identically to the full writer."
  }

  assert {
    condition     = tomap(azapi_resource_action.p2s_gateway_vpn_server_configuration_tags["cfg_tagged"].body.properties.tags) == tomap({ env = "test", owner = "alz" })
    error_message = "The tag writer must carry the configured tags verbatim."
  }

  assert {
    condition     = azapi_resource_action.p2s_gateway_vpn_server_configuration_tags["cfg_bare"].body.properties.tags != null && length(azapi_resource_action.p2s_gateway_vpn_server_configuration_tags["cfg_bare"].body.properties.tags) == 0
    error_message = "A configuration with no tags must still PUT an empty map, never a null and never an omitted key."
  }

  assert {
    condition     = azapi_resource_action.p2s_gateway_vpn_server_configuration_tags["cfg_tagged"].method == "PUT" && azapi_resource_action.p2s_gateway_vpn_server_configuration_tags["cfg_tagged"].type == "Microsoft.Resources/tags@2021-04-01"
    error_message = "The tag writer must be a PUT against Microsoft.Resources/tags@2021-04-01: that is what replaces the whole tag set instead of merging into it."
  }

  assert {
    condition     = !can(azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_tagged"].body.tags) && !can(azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.tags)
    error_message = "The merge writer must NOT carry a tags key in its body: a merge writer can never remove a tag (REG-1)."
  }

  assert {
    condition     = length(azapi_resource_action.p2s_gateway_vpn_server_configuration_tags) == length(azapi_resource.p2s_gateway_vpn_server_configuration)
    error_message = "Tag writers must be created for VPN server configurations only."
  }
}

run "tag_writer_targets_the_full_writers_id" {
  command = apply

  variables {
    p2s_gateway_vpn_server_configurations = {
      cfg_tagged = {
        name                     = "vpnsc-tagged"
        virtual_hub_key          = "hub_a"
        vpn_authentication_types = ["Certificate"]
        tags                     = { env = "test" }
      }
    }
    p2s_gateways = {}
  }

  assert {
    condition     = azapi_resource_action.p2s_gateway_vpn_server_configuration_tags["cfg_tagged"].resource_id == "${azapi_resource.p2s_gateway_vpn_server_configuration["cfg_tagged"].id}/providers/Microsoft.Resources/tags/default"
    error_message = "The tag writer must target the FULL writer's ARM id plus /providers/Microsoft.Resources/tags/default."
  }
}

run "p2s_gateway_genesis_with_two_tags" {
  command = apply

  variables {
    p2s_gateway_vpn_server_configurations = {
      cfg_gw = {
        name                     = "vpnsc-gw"
        virtual_hub_key          = "hub_a"
        vpn_authentication_types = ["Certificate"]
      }
    }
    p2s_gateways = {
      gw_a = {
        name                                     = "p2sgw-tags"
        virtual_hub_key                          = "hub_a"
        scale_unit                               = 1
        p2s_gateway_vpn_server_configuration_key = "cfg_gw"
        tags                                     = { keep = "1", drop = "2" }
        connection_configuration = {
          name = "conn-a"
          vpn_client_address_pool = {
            address_prefixes = ["10.100.0.0/24"]
          }
        }
      }
    }
  }

  assert {
    condition     = length(azapi_resource.p2s_gateway["gw_a"].tags) == 2 && azapi_resource.p2s_gateway["gw_a"].tags["drop"] == "2"
    error_message = "Genesis must put BOTH tags on the gateway, otherwise the removal run below proves nothing."
  }
}

run "p2s_gateway_tag_removal_is_not_ignored" {
  command = apply

  variables {
    p2s_gateway_vpn_server_configurations = {
      cfg_gw = {
        name                     = "vpnsc-gw"
        virtual_hub_key          = "hub_a"
        vpn_authentication_types = ["Certificate"]
      }
    }
    p2s_gateways = {
      gw_a = {
        name                                     = "p2sgw-tags"
        virtual_hub_key                          = "hub_a"
        scale_unit                               = 1
        p2s_gateway_vpn_server_configuration_key = "cfg_gw"
        tags                                     = { keep = "1" }
        connection_configuration = {
          name = "conn-a"
          vpn_client_address_pool = {
            address_prefixes = ["10.100.0.0/24"]
          }
        }
      }
    }
  }

  assert {
    condition     = length(azapi_resource.p2s_gateway["gw_a"].tags) == 1 && !can(azapi_resource.p2s_gateway["gw_a"].tags["drop"])
    error_message = "Removing a key from a p2s gateway's tags must remove it from the resource: `tags` must NOT be in azapi_resource.p2s_gateway's lifecycle.ignore_changes, or the gateway silently joins REG-1."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_a"].tags["keep"] == "1"
    error_message = "Removing one tag must not disturb the others."
  }

  assert {
    condition     = !can(azapi_resource.p2s_gateway["gw_a"].body.tags)
    error_message = "The p2s gateway must carry tags on its `tags` argument, never in `body`."
  }
}
