mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-forcenew"
    }
  }

  mock_data "azapi_client_config" {
    defaults = {
      subscription_id = "00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_virtual_hubs = "Microsoft.Network/virtualHubs@2025-07-01"
  }

  virtual_hubs = {
    hub_a = {
      name                                   = "vhub-forcenew"
      location                               = "uksouth"
      resource_group_name                    = "rg-test"
      address_prefix                         = "10.0.0.0/23"
      virtual_wan_id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
      sku                                    = "Standard"
      hub_routing_preference                 = "ExpressRoute"
      virtual_router_auto_scale_min_capacity = 2
    }
  }
}

run "genesis" {
  command = apply

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.addressPrefix == "10.0.0.0/23"
    error_message = "the state body must carry the configured address prefix for the later guard runs to be meaningful."
  }

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.sku == "Standard"
    error_message = "the state body must carry the configured sku for the later guard runs to be meaningful."
  }
}

run "address_prefix_change_fails" {
  command = plan

  variables {
    virtual_hubs = {
      hub_a = {
        name                                   = "vhub-forcenew"
        location                               = "uksouth"
        resource_group_name                    = "rg-test"
        address_prefix                         = "10.9.0.0/23"
        virtual_wan_id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        sku                                    = "Standard"
        hub_routing_preference                 = "ExpressRoute"
        virtual_router_auto_scale_min_capacity = 2
      }
    }
  }

  expect_failures = [azapi_update_resource.this]
}

run "sku_change_fails" {
  command = plan

  variables {
    virtual_hubs = {
      hub_a = {
        name                                   = "vhub-forcenew"
        location                               = "uksouth"
        resource_group_name                    = "rg-test"
        address_prefix                         = "10.0.0.0/23"
        virtual_wan_id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        sku                                    = "Basic"
        hub_routing_preference                 = "ExpressRoute"
        virtual_router_auto_scale_min_capacity = 2
      }
    }
  }

  expect_failures = [azapi_update_resource.this]
}

run "sku_removal_fails" {
  command = plan

  variables {
    virtual_hubs = {
      hub_a = {
        name                                   = "vhub-forcenew"
        location                               = "uksouth"
        resource_group_name                    = "rg-test"
        address_prefix                         = "10.0.0.0/23"
        virtual_wan_id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        sku                                    = null
        hub_routing_preference                 = "ExpressRoute"
        virtual_router_auto_scale_min_capacity = 2
      }
    }
  }

  expect_failures = [azapi_update_resource.this]
}

run "virtual_wan_id_change_fails" {
  command = plan

  variables {
    virtual_hubs = {
      hub_a = {
        name                                   = "vhub-forcenew"
        location                               = "uksouth"
        resource_group_name                    = "rg-test"
        address_prefix                         = "10.0.0.0/23"
        virtual_wan_id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-OTHER"
        sku                                    = "Standard"
        hub_routing_preference                 = "ExpressRoute"
        virtual_router_auto_scale_min_capacity = 2
      }
    }
  }

  expect_failures = [azapi_update_resource.this]
}

run "mutable_changes_pass" {
  command = plan

  variables {
    virtual_hubs = {
      hub_a = {
        name                                   = "vhub-forcenew"
        location                               = "uksouth"
        resource_group_name                    = "rg-test"
        address_prefix                         = "10.0.0.0/23"
        virtual_wan_id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        sku                                    = "Standard"
        hub_routing_preference                 = "ASPath"
        tags                                   = { env = "test" }
        virtual_router_auto_scale_min_capacity = 4
      }
    }
  }

  assert {
    condition     = azapi_update_resource.this["hub_a"].body.properties.hubRoutingPreference == "ASPath"
    error_message = "a day-2-mutable change must reach the merge body without tripping the ForceNew guard."
  }
}

run "virtual_wan_id_case_only_passes" {
  command = plan

  variables {
    virtual_hubs = {
      hub_a = {
        name                                   = "vhub-forcenew"
        location                               = "uksouth"
        resource_group_name                    = "rg-test"
        address_prefix                         = "10.0.0.0/23"
        virtual_wan_id                         = "/SUBSCRIPTIONS/00000000-0000-0000-0000-000000000000/RESOURCEGROUPS/rg-test/PROVIDERS/Microsoft.Network/VIRTUALWANS/vwan-test"
        sku                                    = "Standard"
        hub_routing_preference                 = "ExpressRoute"
        virtual_router_auto_scale_min_capacity = 2
      }
    }
  }

  assert {
    condition     = azapi_update_resource.this["hub_a"].resource_id == azapi_resource.this["hub_a"].id
    error_message = "a case-only Virtual WAN ID difference must not trip the ForceNew guard: ARM resource IDs are case-insensitive and both sides are lowered."
  }
}
