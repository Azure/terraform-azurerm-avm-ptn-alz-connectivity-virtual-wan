mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
    }
  }
}
mock_provider "random" {}

override_module {
  target = module.regions
  outputs = {
    regions_by_name = {
      swedencentral = {
        zones = ["1", "2", "3"]
      }
    }
  }
}

override_module {
  target = module.virtual_wan
}

variables {
  enable_telemetry = false

  virtual_wan_settings = {
    enabled_resources = {
      ddos_protection_plan = false
    }
  }

  virtual_hubs = {
    swedencentral = {
      location          = "swedencentral"
      default_parent_id = "/subscriptions/ABCDEF00-0000-0000-0000-00000000AAAA/resourceGroups/RG-Test"
      enabled_resources = {
        firewall                              = false
        firewall_policy                       = false
        bastion                               = false
        virtual_network_gateway_express_route = false
        virtual_network_gateway_vpn           = false
        private_dns_zones                     = false
        private_dns_resolver                  = false
        sidecar_virtual_network               = false
      }
    }
  }
}

run "subscription_id_is_lower_case" {
  command = apply

  assert {
    condition     = local.hub_virtual_networks_subscription_ids["swedencentral"] == "abcdef00-0000-0000-0000-00000000aaaa"
    error_message = "The hub subscription id must be lower case whatever case the resource group id uses."
  }

  assert {
    condition     = local.hub_virtual_networks_resource_group_names["swedencentral"] == "RG-Test"
    error_message = "The resource group name must keep the case it was given."
  }
}
