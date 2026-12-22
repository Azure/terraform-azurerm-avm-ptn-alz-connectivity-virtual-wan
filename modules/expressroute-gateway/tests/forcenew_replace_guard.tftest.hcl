mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteGateways/ergw-guard"
    }
  }
}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_express_route_gateways = "Microsoft.Network/expressRouteGateways@2025-07-01"
  }
}

run "create_on_hub_a" {
  command = apply

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-guard"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a"
        location            = "uksouth"
        resource_group_name = "rg-test"
        scale_units         = 2
      }
    }
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.virtualHub.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a"
    error_message = "The applied state body must carry hub A; every later run in this file depends on it."
  }
}

run "hub_change_fails_at_plan" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-guard"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-b"
        location            = "uksouth"
        resource_group_name = "rg-test"
        scale_units         = 2
      }
    }
  }

  expect_failures = [
    azapi_update_resource.this,
  ]
}

run "unchanged_hub_still_plans" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-guard"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-a"
        location            = "uksouth"
        resource_group_name = "rg-test"
        scale_units         = 8
      }
    }
  }

  assert {
    condition     = azapi_update_resource.this["gw_a"].body.properties.autoScaleConfiguration.bounds.min == 8
    error_message = "scale_units is not ForceNew (express_route_gateway_resource.go L65-L69), so the guard must let it through to the merge writer."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.autoScaleConfiguration.bounds.min == 2
    error_message = "lifecycle.ignore_changes = [body] must pin the full writer's body to the create-time value; if this ever fails, the precondition is reading configuration rather than state and the guard is worthless."
  }
}

run "hub_case_difference_is_not_a_change" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-guard"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/RG-TEST/providers/Microsoft.Network/virtualHubs/VHUB-A"
        location            = "uksouth"
        resource_group_name = "rg-test"
        scale_units         = 2
      }
    }
  }

  assert {
    condition     = azapi_update_resource.this["gw_a"].resource_id == azapi_resource.this["gw_a"].id
    error_message = "The merge writer must still be wired to the full writer once the case-only hub difference has passed the guard."
  }
}

run "hub_cannot_be_removed_from_config" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-guard"
        virtual_hub_id      = null
        location            = "uksouth"
        resource_group_name = "rg-test"
        scale_units         = 2
      }
    }
  }

  expect_failures = [
    var.expressroute_gateways,
  ]
}
