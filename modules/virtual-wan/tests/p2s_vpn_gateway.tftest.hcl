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

run "genesis" {
  command = apply

  variables {
    p2s_gateway_vpn_server_configurations = {
      cfg_bare = {
        name                     = "vpnsc-bare"
        virtual_hub_key          = "hub_a"
        vpn_authentication_types = ["Certificate"]
      }
    }
    p2s_gateways = {
      gw_bare = {
        name                                     = "p2sgw-bare"
        virtual_hub_key                          = "hub_a"
        scale_unit                               = 1
        p2s_gateway_vpn_server_configuration_key = "cfg_bare"
        connection_configuration = {
          name = "conn-bare"
          vpn_client_address_pool = {
            address_prefixes = ["10.100.0.0/24"]
          }
        }
      }
    }
  }

  assert {
    condition     = azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].resource_id == azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].id
    error_message = "The merge writer's resource_id must come from the full writer's id, not be constructed -- that reference is what orders the two writers."
  }

  assert {
    condition     = length(azapi_resource.p2s_gateway) == 1 && length(azapi_resource.p2s_gateway_vpn_server_configuration) == 1 && length(azapi_update_resource.p2s_gateway_vpn_server_configuration) == 1
    error_message = "The candidate-1 pair and the plain gateway must all apply cleanly."
  }
}

run "p2s_optionals_all_null" {
  command = plan

  override_data {
    target = data.azapi_resource.existing_p2s_gateway["gw_bare"]
    values = {
      output = {
        properties = {
          p2SConnectionConfigurations = []
        }
      }
    }
  }

  variables {
    p2s_gateway_vpn_server_configurations = {
      cfg_bare = {
        name                     = "vpnsc-bare"
        virtual_hub_key          = "hub_a"
        vpn_authentication_types = ["Certificate"]
      }
    }
    p2s_gateways = {
      gw_bare = {
        name                                     = "p2sgw-bare"
        virtual_hub_key                          = "hub_a"
        scale_unit                               = 1
        p2s_gateway_vpn_server_configuration_key = "cfg_bare"
        connection_configuration = {
          name = "conn-bare"
          vpn_client_address_pool = {
            address_prefixes = ["10.100.0.0/24"]
          }
        }
      }
    }
  }

  assert {
    condition     = length(azapi_update_resource.p2s_gateway_vpn_server_configuration) == 1
    error_message = "The VPN server configuration owns a child collection (properties.configurationPolicyGroups) and must be written by the candidate-1 pair, not by a lone full writer."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].parent_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
    error_message = "The VPN server configuration must parent on the hub's resource group, composed from the provider subscription."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_bare"].parent_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
    error_message = "The P2S gateway must parent on the hub's resource group, composed from the provider subscription."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.vpnAuthenticationTypes == tolist(["Certificate"])
    error_message = "vpn_authentication_types must map to properties.vpnAuthenticationTypes."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.aadAuthenticationParameters == null
    error_message = "aadAuthenticationParameters must be null, and so pruned by ignore_null_property, when no AAD block is supplied -- matching the AzureRM expander returning nil."
  }

  assert {
    condition     = length(azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.vpnClientRevokedCertificates) == 0
    error_message = "vpnClientRevokedCertificates must be sent as an empty array at create; the AzureRM expander returned a non-nil empty slice."
  }

  assert {
    condition     = length(azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.vpnClientIpsecPolicies) == 0
    error_message = "vpnClientIpsecPolicies must be sent as an empty array at create; the AzureRM expander returned a non-nil empty slice."
  }

  assert {
    condition     = length(azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.vpnProtocols) == 0
    error_message = "vpnProtocols must be sent as an empty array at create; the AzureRM expander returned a non-nil empty slice."
  }

  assert {
    condition     = length(azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.vpnClientRootCertificates) == 0
    error_message = "vpnClientRootCertificates must be an empty array when no client_root_certificate is supplied."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].sensitive_body == null
    error_message = "sensitive_body must be null in state. Write-only, so this holds regardless of configuration."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].sensitive_body_version == null
    error_message = "sensitive_body_version must be left null on the full writer; a stale version wipes the live certificate list."
  }

  assert {
    condition     = azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].sensitive_body_version == null
    error_message = "sensitive_body_version must be left null on the merge writer; a stale version wipes the live certificate list."
  }

  assert {
    condition     = !can(azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.vpnProtocols)
    error_message = "The merge writer must NOT declare vpnProtocols -- it is Computed, and an empty array replaces rather than merges, so declaring it would clear ARM's value on every day-2 edit."
  }

  assert {
    condition     = !can(azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.vpnClientIpsecPolicies)
    error_message = "The merge writer must NOT declare vpnClientIpsecPolicies -- no input drives it, so AzureRM never wrote it after create."
  }

  assert {
    condition     = !can(azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.vpnClientRevokedCertificates)
    error_message = "The merge writer must NOT declare vpnClientRevokedCertificates -- no input drives it, so AzureRM never wrote it after create."
  }

  assert {
    condition     = !can(azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.configurationPolicyGroups)
    error_message = "configurationPolicyGroups must never appear in the full writer's body -- it is the child collection the candidate-1 pattern protects."
  }

  assert {
    condition     = !can(azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].body.properties.configurationPolicyGroups)
    error_message = "configurationPolicyGroups must never appear in the merge writer's body."
  }

  assert {
    condition     = azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].type == azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].type
    error_message = "Both writers must target the same resource type."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_bare"].body.properties.vpnGatewayScaleUnit == 1
    error_message = "scale_unit must map to properties.vpnGatewayScaleUnit."
  }

  assert {
    condition     = !can(azapi_resource.p2s_gateway["gw_bare"].body.properties.customDnsServers)
    error_message = "customDnsServers must be absent when dns_servers is null, matching AzureRM's len() != 0 guard."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_bare"].body.properties.isRoutingPreferenceInternet == false
    error_message = "isRoutingPreferenceInternet must reproduce the AzureRM schema default false, which Create sent unconditionally."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.enableInternetSecurity == false
    error_message = "enableInternetSecurity must reproduce the AzureRM schema default false, which the expander sent unconditionally."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].name == "conn-bare"
    error_message = "The connection configuration must be carried at properties.p2SConnectionConfigurations, spelled with a capital S."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.vpnClientAddressPool.addressPrefixes == tolist(["10.100.0.0/24"])
    error_message = "address_prefixes must map to properties.p2SConnectionConfigurations[*].properties.vpnClientAddressPool.addressPrefixes."
  }

  assert {
    condition     = !can(azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.routingConfiguration)
    error_message = "routingConfiguration must be absent; the AzureRM expander returned nil and this module exposes no route input."
  }

  assert {
    condition     = tolist(azapi_resource.p2s_gateway["gw_bare"].replace_triggers_refs) == tolist(["properties.isRoutingPreferenceInternet", "properties.virtualHub.id", "properties.vpnServerConfiguration.id"])
    error_message = "The P2S gateway must carry replace_triggers_refs for all three body-level ForceNew fields azurerm declared at L62, L69 and L174."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_bare"].response_export_values != null && length(azapi_resource.p2s_gateway["gw_bare"].response_export_values) == 0
    error_message = "response_export_values must be declared and EMPTY on the P2S gateway: present per TFFR4 (Severity-MUST), empty because nothing reads .output."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].response_export_values != null && length(azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].response_export_values) == 0
    error_message = "response_export_values must be declared and EMPTY on the VPN server configuration full writer."
  }

  assert {
    condition     = azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].response_export_values != null && length(azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].response_export_values) == 0
    error_message = "response_export_values must be declared and EMPTY on the VPN server configuration merge writer."
  }

  assert {
    condition     = length(local.vpn_server_configuration_full_writer_ignored_attributes) == 17
    error_message = "The full writer's ignore_changes list must hold all 17 non-skippable configurable azapi_resource attributes."
  }

  assert {
    condition     = contains(local.vpn_server_configuration_full_writer_ignored_attributes, "response_export_values")
    error_message = "response_export_values must be in the full writer's ignore_changes list -- it is the attribute that drove the measured spurious update in testing."
  }

  assert {
    condition     = contains(local.vpn_server_configuration_full_writer_ignored_attributes, "sensitive_body")
    error_message = "sensitive_body must be in the full writer's ignore_changes list; certificate rotation has to flow through the merge writer instead."
  }

  assert {
    condition     = !contains(local.vpn_server_configuration_full_writer_ignored_attributes, "timeouts")
    error_message = "timeouts must NOT be silenced -- it is skip_on:update, so a diff on it makes no ARM call."
  }

  assert {
    condition     = !contains(local.vpn_server_configuration_full_writer_ignored_attributes, "retry")
    error_message = "retry must NOT be silenced -- it is skip_on:update, so a diff on it makes no ARM call."
  }

  assert {
    condition     = !contains(local.vpn_server_configuration_full_writer_ignored_attributes, "name") && !contains(local.vpn_server_configuration_full_writer_ignored_attributes, "location") && !contains(local.vpn_server_configuration_full_writer_ignored_attributes, "parent_id")
    error_message = "name, location and parent_id must NOT be silenced -- they are ForceNew on azapi and are the entire ForceNew surface of azurerm_vpn_server_configuration."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].timeouts.create == "90m" && azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].timeouts.read == "5m" && azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].timeouts.update == "90m" && azapi_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].timeouts.delete == "90m"
    error_message = "azurerm_vpn_server_configuration defaulted to Create 90m, Read 5m, Update 90m, Delete 90m."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_bare"].timeouts.create == "90m" && azapi_resource.p2s_gateway["gw_bare"].timeouts.read == "5m" && azapi_resource.p2s_gateway["gw_bare"].timeouts.update == "90m" && azapi_resource.p2s_gateway["gw_bare"].timeouts.delete == "90m"
    error_message = "azurerm_point_to_site_vpn_gateway defaulted to Create 90m, Read 5m, Update 90m, Delete 90m."
  }

  assert {
    condition     = azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].timeouts.create == "90m" && azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_bare"].timeouts.update == "90m"
    error_message = "The merge writer's create is the first merge PUT, so it takes azurerm_vpn_server_configuration's 90m update budget."
  }
}

run "p2s_optionals_all_set" {
  command = plan

  variables {
    tags = { env = "test" }
    p2s_gateway_vpn_server_configurations = {
      cfg_full = {
        name                     = "vpnsc-full"
        virtual_hub_key          = "hub_a"
        vpn_authentication_types = ["Certificate", "AAD"]
        tags                     = { owner = "net" }
        client_root_certificate = {
          name             = "root-a"
          public_cert_data = "MIICNotARealCertificateJustTestData"
        }
        azure_active_directory_authentication = {
          audience = "c632b3df-fb67-4d84-bdcf-b95ad541b5c8"
          issuer   = "https://sts.windows.net/11111111-1111-1111-1111-111111111111/"
          tenant   = "https://login.microsoftonline.com/11111111-1111-1111-1111-111111111111"
        }
      }
    }
    p2s_gateways = {
      gw_full = {
        name                                     = "p2sgw-full"
        virtual_hub_key                          = "hub_a"
        scale_unit                               = 2
        dns_servers                              = ["10.0.0.4", "10.0.0.5"]
        tags                                     = { owner = "net" }
        p2s_gateway_vpn_server_configuration_key = "cfg_full"
        connection_configuration = {
          name = "conn-full"
          vpn_client_address_pool = {
            address_prefixes = ["10.100.0.0/24", "10.101.0.0/24"]
          }
        }
      }
    }
  }

  assert {
    condition     = !can(azapi_resource.p2s_gateway_vpn_server_configuration["cfg_full"].body.properties.vpnClientRootCertificates[0].publicCertData)
    error_message = "public_cert_data must never appear in body; it belongs in sensitive_body."
  }

  assert {
    condition     = !can(azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_full"].body.properties.vpnClientRootCertificates[0].publicCertData)
    error_message = "public_cert_data must never appear in the merge writer's body either."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_full"].body.properties.vpnClientRootCertificates[0].name == "root-a"
    error_message = "The certificate name must be in body so azapi can match the sensitive_body list item to it by name."
  }

  assert {
    condition     = azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_full"].body.properties.vpnClientRootCertificates[0].name == "root-a"
    error_message = "The certificate name must be in the merge writer's body for the same reason."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_full"].sensitive_body == null
    error_message = "sensitive_body must stay null in state even when a certificate is configured; that is what keeps public_cert_data out of state, unlike azurerm."
  }

  assert {
    condition     = azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_full"].sensitive_body == null
    error_message = "The merge writer's sensitive_body must stay null in state even when a certificate is configured."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_full"].body.properties.aadAuthenticationParameters.aadTenant == "https://login.microsoftonline.com/11111111-1111-1111-1111-111111111111"
    error_message = "tenant must map to properties.aadAuthenticationParameters.aadTenant."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_full"].body.properties.aadAuthenticationParameters.aadAudience == "c632b3df-fb67-4d84-bdcf-b95ad541b5c8"
    error_message = "audience must map to properties.aadAuthenticationParameters.aadAudience."
  }

  assert {
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_full"].body.properties.aadAuthenticationParameters.aadIssuer == "https://sts.windows.net/11111111-1111-1111-1111-111111111111/"
    error_message = "issuer must map to properties.aadAuthenticationParameters.aadIssuer."
  }

  assert {
    condition     = azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_full"].body.properties.aadAuthenticationParameters.aadTenant == "https://login.microsoftonline.com/11111111-1111-1111-1111-111111111111"
    error_message = "The merge writer must declare aadAuthenticationParameters; AzureRM's Update wrote it under d.HasChange."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_full"].body.properties.customDnsServers == tolist(["10.0.0.4", "10.0.0.5"])
    error_message = "dns_servers must map to properties.customDnsServers when non-empty."
  }

  assert {
    condition     = !can(azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_full"].body.tags)
    error_message = "The merge writer must NOT carry a tags body key: a merge writer can never remove a tag (REG-1)."
  }

  assert {
    condition     = azapi_resource_action.p2s_gateway_vpn_server_configuration_tags["cfg_full"].body.properties.tags.owner == "net"
    error_message = "The tag writer must carry the configured tags for the VPN server configuration."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_full"].tags.owner == "net" && !can(azapi_resource.p2s_gateway["gw_full"].tags.env)
    error_message = "A per-gateway tags map must replace var.tags rather than merge with it, as locals.tf specifies."
  }
}

run "p2s_tags_fall_back_to_var_tags" {
  command = plan

  variables {
    tags = { env = "test" }
    p2s_gateway_vpn_server_configurations = {
      cfg_a = {
        name                     = "vpnsc-a"
        virtual_hub_key          = "hub_a"
        vpn_authentication_types = ["Certificate"]
      }
    }
    p2s_gateways = {
      gw_a = {
        name                                     = "p2sgw-a"
        virtual_hub_key                          = "hub_a"
        scale_unit                               = 1
        p2s_gateway_vpn_server_configuration_key = "cfg_a"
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
    condition     = azapi_resource.p2s_gateway_vpn_server_configuration["cfg_a"].tags.env == "test"
    error_message = "var.tags must reach the VPN server configuration when its own tags map is null."
  }

  assert {
    condition     = azapi_resource.p2s_gateway["gw_a"].tags.env == "test"
    error_message = "var.tags must reach the P2S gateway when its own tags map is null."
  }

  assert {
    condition     = azapi_resource_action.p2s_gateway_vpn_server_configuration_tags["cfg_a"].body.properties.tags.env == "test"
    error_message = "var.tags must reach the tag writer's body when the per-resource map is null."
  }

  assert {
    condition     = !can(azapi_update_resource.p2s_gateway_vpn_server_configuration["cfg_a"].body.tags)
    error_message = "The merge writer must NOT carry a tags body key: a merge writer can never remove a tag (REG-1)."
  }
}

run "p2s_empty_maps" {
  command = plan

  assert {
    condition     = length(azapi_resource.p2s_gateway) == 0 && length(azapi_resource.p2s_gateway_vpn_server_configuration) == 0 && length(azapi_update_resource.p2s_gateway_vpn_server_configuration) == 0 && length(azapi_resource_action.p2s_gateway_vpn_server_configuration_tags) == 0
    error_message = "Empty p2s_gateways and p2s_gateway_vpn_server_configurations maps must create no resources, the tag writer included: its for_each is the same map as the full writer's, so a tag writer exists if and only if a configuration does."
  }
}

run "omitted_p2s_routing_preserves_existing_arm_value" {
  command = plan

  variables {
    p2s_gateway_vpn_server_configurations = {
      cfg_bare = {
        name                     = "vpnsc-bare"
        virtual_hub_key          = "hub_a"
        vpn_authentication_types = ["Certificate"]
      }
    }
    p2s_gateways = {
      gw_bare = {
        name                                     = "p2sgw-bare"
        virtual_hub_key                          = "hub_a"
        scale_unit                               = 1
        p2s_gateway_vpn_server_configuration_key = "cfg_bare"
        connection_configuration = {
          name = "conn-bare"
          vpn_client_address_pool = {
            address_prefixes = ["10.100.0.0/24"]
          }
        }
      }
    }
  }

  override_data {
    target = data.azapi_resource.existing_p2s_gateway["gw_bare"]
    values = {
      output = {
        properties = {
          p2SConnectionConfigurations = [{
            name = "conn-bare"
            properties = {
              routingConfiguration = {
                associatedRouteTable = {
                  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a/hubRouteTables/defaultRouteTable"
                }
                propagatedRouteTables = {
                  ids    = [{ id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a/hubRouteTables/noneRouteTable" }]
                  labels = ["none"]
                }
                inboundRouteMap = {
                  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a/routeMaps/inbound"
                }
                outboundRouteMap = {
                  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a/routeMaps/outbound"
                }
                vnetRoutes = {
                  bgpConnections = [{
                    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a/bgpConnections/primary-nva1"
                  }]
                  staticRoutes = []
                  staticRoutesConfig = {
                    propagateStaticRoutes          = true
                    vnetLocalRouteOverrideCriteria = "Contains"
                  }
                }
              }
            }
          }]
        }
      }
    }
  }

  assert {
    condition = (
      azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.routingConfiguration.associatedRouteTable.id ==
      "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a/hubRouteTables/defaultRouteTable" &&
      azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.routingConfiguration.propagatedRouteTables.ids[0].id ==
      "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a/hubRouteTables/noneRouteTable" &&
      azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.routingConfiguration.propagatedRouteTables.labels == ["none"] &&
      azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.routingConfiguration.inboundRouteMap.id ==
      "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a/routeMaps/inbound" &&
      azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.routingConfiguration.outboundRouteMap.id ==
      "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a/routeMaps/outbound" &&
      azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.routingConfiguration.vnetRoutes.staticRoutesConfig.propagateStaticRoutes &&
      azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.routingConfiguration.vnetRoutes.staticRoutesConfig.vnetLocalRouteOverrideCriteria == "Contains" &&
      !contains(keys(azapi_resource.p2s_gateway["gw_bare"].body.properties.p2SConnectionConfigurations[0].properties.routingConfiguration.vnetRoutes), "bgpConnections")
    )
    error_message = "Omitted P2S routing must preserve writable ARM routing fields and filter the read-only BGP back-reference."
  }

  assert {
    condition = (
      data.azapi_resource.existing_p2s_gateway["gw_bare"].ignore_not_found &&
      data.azapi_resource.existing_p2s_gateway["gw_bare"].response_export_values == ["properties.p2SConnectionConfigurations"]
    )
    error_message = "The preservation read must tolerate a new gateway's 404 and export only its inline connection configurations."
  }
}
