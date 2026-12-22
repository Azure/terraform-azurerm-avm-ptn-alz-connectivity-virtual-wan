mock_provider "azapi" {}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_express_route_gateways = "Microsoft.Network/expressRouteGateways@2025-07-01"
  }
}

run "valid_hub_id_passes" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-valid"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
      }
    }
  }

  assert {
    condition     = azapi_resource.this["gw_a"].parent_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
    error_message = "A valid hub ID must pass validation and still feed the parent_id reconstruction that the validation exists to protect."
  }
}

run "lowercased_hub_id_passes" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-lower"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourcegroups/rg-hub/providers/microsoft.network/virtualhubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
      }
    }
  }

  assert {
    condition     = length(azapi_resource.this) == 1
    error_message = "A lowercased virtualHubs ID must still pass: ARM IDs are case-insensitive."
  }
}

run "null_gateways_passes" {
  command = plan

  variables {
    expressroute_gateways = null
  }

  assert {
    condition     = length(azapi_resource.this) == 0
    error_message = "A null `expressroute_gateways` map must short-circuit the resource ID validation and create nothing."
  }
}

run "empty_gateways_passes" {
  command = plan

  variables {
    expressroute_gateways = {}
  }

  assert {
    condition     = length(azapi_resource.this) == 0
    error_message = "An empty `expressroute_gateways` map must pass the resource ID validation and create nothing."
  }
}

run "malformed_hub_id_fails" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-bad"
        virtual_hub_id      = "not-a-resource-id"
        location            = "uksouth"
        resource_group_name = "rg-test"
      }
    }
  }

  expect_failures = [var.expressroute_gateways]
}

run "wrong_resource_type_hub_id_fails" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-wrongtype"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualWans/vwan-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
      }
    }
  }

  expect_failures = [var.expressroute_gateways]
}

run "management_group_scoped_hub_id_fails" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-mgscope"
        virtual_hub_id      = "/providers/Microsoft.Management/managementGroups/mg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
      }
    }
  }

  expect_failures = [var.expressroute_gateways]
}

run "one_bad_entry_among_many_fails" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_good = {
        name                = "ergw-a"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-a"
        location            = "uksouth"
        resource_group_name = "rg-test"
      }
      gw_bad = {
        name                = "ergw-b"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Network/virtualHubs/vhub-b"
        location            = "ukwest"
        resource_group_name = "rg-test"
      }
    }
  }

  expect_failures = [var.expressroute_gateways]
}
