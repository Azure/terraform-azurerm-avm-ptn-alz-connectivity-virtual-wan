mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000001"
    }
  }
}

mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = { subscription_id = "00000000-0000-0000-0000-000000000001" }
  }
}

mock_provider "random" {}

override_module {
  target = module.regions
  outputs = {
    regions_by_name = {
      eastus = { zones = ["1", "2", "3"] }
    }
  }
}

override_module {
  target = module.virtual_wan
}

override_module {
  target          = module.virtual_network_side_car["hub"]
  override_during = plan
  outputs = {
    resource_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test"
    subnets     = {}
  }
}

variables {
  enable_telemetry = false
  tags             = { owner = "root" }
  virtual_wan_settings = {
    enabled_resources = { ddos_protection_plan = false }
  }
  virtual_hubs = {
    hub = {
      location          = "eastus"
      default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-test"
      enabled_resources = {
        firewall                              = false
        firewall_policy                       = false
        bastion                               = false
        virtual_network_gateway_express_route = false
        virtual_network_gateway_vpn           = false
        private_dns_zones                     = false
        private_dns_resolver                  = true
        sidecar_virtual_network               = true
      }
      private_dns_resolver = {
        inbound_endpoints = {
          static = {
            subnet_name                  = "inbound"
            private_ip_allocation_method = "Static"
            private_ip_address           = "10.0.1.4"
            tags                         = { owner = "inbound" }
          }
          dynamic = { subnet_name = "inbound-dynamic" }
        }
        outbound_endpoints = {
          primary = {
            subnet_name = "outbound"
            tags        = { owner = "outbound" }
            forwarding_ruleset = {
              default = {
                rules = {}
                tags  = { owner = "ruleset" }
              }
            }

          }
        }
      }
    }
  }
}

run "legacy_output_values_are_available_in_plan" {
  command = plan

  override_module {
    target          = module.dns_resolver["hub"]
    override_during = plan
    outputs = {
      name        = "resolver"
      resource_id = "/resolver"
      resource = {
        id   = "/resolver", name = "resolver", location = "eastus", resource_group_name = "rg-test"
        tags = {}, virtual_network_id = "/vnet", dns_resolver_state = "ignored", provisioning_state = "ignored"
      }

      inbound_endpoints = {
        static = {
          id                = "/in-static", name = "in-static", location = "eastus", private_dns_resolver_id = "/resolver", tags = {}
          ip_configurations = [{ subnet_id = null, private_ip_allocation_method = null, private_ip_address = null }]
          subnet_id         = null, private_ip_allocation_method = null, private_ip_address = null, provisioning_state = "ignored"
        }
        dynamic = {
          id                = "/in-dynamic", name = "in-dynamic", location = "eastus", private_dns_resolver_id = "/resolver", tags = {}
          ip_configurations = [{ subnet_id = null, private_ip_allocation_method = null, private_ip_address = "10.0.2.7" }]
          subnet_id         = null, private_ip_allocation_method = null, private_ip_address = "10.0.2.7", provisioning_state = "ignored"
        }
      }
      outbound_endpoints = {
        primary = {
          id        = "/outbound", name = "outbound", location = "eastus", private_dns_resolver_id = "/resolver"
          subnet_id = null, tags = {}, provisioning_state = "ignored"
        }
      }
      forwarding_rulesets = {
        "primary-ruleset-primary-default" = {
          id                                         = "/ruleset", name = "ruleset-primary-default", location = "eastus", resource_group_name = "rg-test"
          private_dns_resolver_outbound_endpoint_ids = null, tags = {}, provisioning_state = "ignored"
        }
      }
      inbound_endpoint_ips = { static = null, dynamic = "10.0.2.7" }
    }
  }

  assert {
    condition = (
      output.private_dns_resolver_resources.hub.inbound_endpoints.static.ip_configurations[0].subnet_id == "${module.virtual_network_side_car["hub"].resource_id}/subnets/inbound" &&
      output.private_dns_resolver_resources.hub.inbound_endpoints.static.ip_configurations[0].private_ip_allocation_method == "Static" &&
      output.private_dns_resolver_resources.hub.inbound_endpoints.static.ip_configurations[0].private_ip_address == "10.0.1.4" &&
      output.private_dns_resolver_resources.hub.inbound_endpoint_ips.static == "10.0.1.4" &&
      output.private_dns_resolver_resources.hub.inbound_endpoint_ips.dynamic == "10.0.2.7" &&
      output.private_dns_resolver_resources.hub.outbound_endpoints.primary.subnet_id == "${module.virtual_network_side_car["hub"].resource_id}/subnets/outbound" &&
      output.private_dns_resolver_resources.hub.forwarding_rulesets["primary-ruleset-primary-default"].private_dns_resolver_outbound_endpoint_ids == tolist(["/outbound"])
    )
    error_message = "Legacy configured endpoint values and outbound IDs must be available even when the new provider response omits them."
  }

  assert {
    condition = (
      toset(keys(output.private_dns_resolver_resources.hub.resource)) == toset(["id", "location", "name", "resource_group_name", "tags", "virtual_network_id", "timeouts"]) &&
      toset(keys(output.private_dns_resolver_resources.hub.inbound_endpoints.static)) == toset(["id", "location", "name", "private_dns_resolver_id", "tags", "timeouts", "ip_configurations"]) &&
      toset(keys(output.private_dns_resolver_resources.hub.outbound_endpoints.primary)) == toset(["id", "location", "name", "private_dns_resolver_id", "subnet_id", "tags", "timeouts"]) &&
      toset(keys(output.private_dns_resolver_resources.hub.forwarding_rulesets["primary-ruleset-primary-default"])) == toset(["id", "location", "name", "private_dns_resolver_outbound_endpoint_ids", "resource_group_name", "tags", "timeouts"]) &&
      output.private_dns_resolver_resources.hub.resource.timeouts == null &&
      output.private_dns_resolver_resources.hub.inbound_endpoints.static.timeouts == null &&
      output.private_dns_resolver_resources.hub.outbound_endpoints.primary.timeouts == null &&
      output.private_dns_resolver_resources.hub.forwarding_rulesets["primary-ruleset-primary-default"].timeouts == null
    )
    error_message = "Resolver resource outputs must keep the legacy attribute sets and unset timeout blocks."
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "legacy_configured_fields_known_on_fresh_plan" {
  command = plan

  assert {
    condition = (
      output.private_dns_resolver_resources.hub.inbound_endpoints.static.ip_configurations[0].subnet_id == "${module.virtual_network_side_car["hub"].resource_id}/subnets/inbound" &&
      output.private_dns_resolver_resources.hub.inbound_endpoints.static.ip_configurations[0].private_ip_address == "10.0.1.4" &&
      output.private_dns_resolver_resources.hub.outbound_endpoints.primary.subnet_id == "${module.virtual_network_side_car["hub"].resource_id}/subnets/outbound"
    )
    error_message = "Configured legacy endpoint values must be known on a fresh plan."
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "legacy_resource_tags_and_outputs_with_real_child" {
  command = apply

  override_resource {
    target = module.dns_resolver["hub"].azapi_resource.this
    values = {
      id     = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-test/providers/Microsoft.Network/dnsResolvers/resolver"
      output = { properties = {} }
    }
  }

  override_resource {
    target = module.dns_resolver["hub"].azapi_resource.inbound_endpoint["static"]
    values = {
      output = { properties = { ipConfigurations = [{ privateIpAddress = "10.0.1.4" }] } }
    }
  }

  override_resource {
    target = module.dns_resolver["hub"].azapi_resource.inbound_endpoint["dynamic"]
    values = {
      output = { properties = { ipConfigurations = [{ privateIpAddress = "10.0.2.7" }] } }
    }
  }

  override_resource {
    target = module.dns_resolver["hub"].azapi_resource.outbound_endpoint["primary"]
    values = {
      id     = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-test/providers/Microsoft.Network/dnsResolvers/resolver/outboundEndpoints/outbound"
      output = { properties = {} }
    }
  }

  override_resource {
    target = module.dns_resolver["hub"].azapi_resource.forwarding_ruleset["primary-ruleset-primary-default"]
    values = {
      id     = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-test/providers/Microsoft.Network/dnsForwardingRulesets/ruleset"
      output = { properties = {} }
    }
  }

  assert {
    condition = (
      module.dns_resolver["hub"].inbound_endpoints["static"].tags == tomap({ owner = "root" }) &&
      module.dns_resolver["hub"].outbound_endpoints["primary"].tags == tomap({ owner = "root" }) &&
      module.dns_resolver["hub"].forwarding_rulesets["primary-ruleset-primary-default"].tags == tomap({ owner = "root" })
    )
    error_message = "The child must preserve old module-level tags instead of applying previously ignored nested tags."
  }

  assert {
    condition = (
      output.private_dns_resolver_resources.hub.inbound_endpoint_ips.static == "10.0.1.4" &&
      output.private_dns_resolver_resources.hub.inbound_endpoint_ips.dynamic == "10.0.2.7" &&
      output.private_dns_resolver_resources.hub.outbound_endpoints.primary.subnet_id == "${module.virtual_network_side_car["hub"].resource_id}/subnets/outbound" &&
      output.private_dns_resolver_resources.hub.forwarding_rulesets["primary-ruleset-primary-default"].private_dns_resolver_outbound_endpoint_ids == tolist([module.dns_resolver["hub"].outbound_endpoints["primary"].id])
    )
    error_message = "The real child output must project configured endpoint IDs and actual inbound IPs."
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "legacy_fields_remain_available_after_apply" {
  command = plan

  assert {
    condition = (
      output.private_dns_resolver_resources.hub.inbound_endpoints.static.ip_configurations[0].subnet_id == "${module.virtual_network_side_car["hub"].resource_id}/subnets/inbound" &&
      output.private_dns_resolver_resources.hub.inbound_endpoints.static.ip_configurations[0].private_ip_address == "10.0.1.4" &&
      output.private_dns_resolver_resources.hub.outbound_endpoints.primary.subnet_id == "${module.virtual_network_side_car["hub"].resource_id}/subnets/outbound" &&
      output.private_dns_resolver_resources.hub.forwarding_rulesets["primary-ruleset-primary-default"].private_dns_resolver_outbound_endpoint_ids == tolist(["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-test/providers/Microsoft.Network/dnsResolvers/resolver/outboundEndpoints/outbound"])
    )
    error_message = "Legacy configured fields and existing outbound endpoint IDs must remain available during later plans."
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}
