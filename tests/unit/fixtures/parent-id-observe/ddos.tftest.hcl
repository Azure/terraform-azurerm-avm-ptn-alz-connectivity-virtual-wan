mock_provider "random" {}
mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = { subscription_id = "00000000-0000-0000-0000-000000000001", subscription_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000001" }
  }
  mock_data "azapi_resource_list" {
    defaults = { output = { firewalls = [] } }
  }
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-test/providers/Microsoft.Network/ddosProtectionPlans/ddos-test"
    }
  }
}

override_resource {
  target = module.virtual_wan[0].module.virtual_hubs.azapi_resource.this["hub"]
  values = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/hub-test" }
}
override_resource {
  target = module.virtual_wan[0].azapi_resource.virtual_wan[0]
  values = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/wan-test" }
}

override_module {
  target  = module.regions
  outputs = { regions_by_name = { eastus = { zones = ["1", "2", "3"] } } }
}

variables {
  enable_telemetry = false
}

run "upper_case_subscription" {
  command = apply
  variables {
    virtual_hubs = {
      hub = {
        location          = "eastus"
        default_parent_id = "/subscriptions/ABCDEF00-0000-0000-0000-00000000AAAA/resourceGroups/rg-test"
        enabled_resources = {
          firewall                              = false, firewall_policy = false, bastion = false
          virtual_network_gateway_express_route = false, virtual_network_gateway_vpn = false
          private_dns_zones                     = false, private_dns_resolver = false, sidecar_virtual_network = false
        }
      }
    }
  }
}
