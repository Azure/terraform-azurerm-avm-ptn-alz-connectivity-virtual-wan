mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/azureFirewalls/fw-mock"
    }
  }

  mock_data "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/azureFirewalls/fw-mock"
      output = {
        properties = {
          hubIPAddresses = {
            privateIPAddress = "10.0.0.4"
            publicIPs = {
              count     = 1
              addresses = [{ address = "20.0.0.1" }]
            }
          }
        }
      }
    }
  }
}

variables {
  enable_telemetry    = false
  location            = "eastus"
  diagnostic_settings = {}
}

run "genesis" {
  command = apply

  variables {
    firewalls = {
      fw_b = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = ""
        sku_tier            = "Standard"
        name                = "fw-b"
        zones               = []
      }
    }
  }

  assert {
    condition     = !can(azapi_resource.fw["fw_b"].body.properties.sku.name)
    error_message = "Genesis must OMIT sku.name for fw_b (empty sku_name, FW L325-330); the addition case depends on it being absent."
  }

  assert {
    condition     = !can(azapi_resource.fw["fw_b"].body.zones)
    error_message = "Genesis must OMIT zones for fw_b (empty zones, FW L279-282); the addition case depends on it being absent."
  }
}

run "absent_unchanged_passes" {
  command = plan

  variables {
    firewalls = {
      fw_b = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = ""
        sku_tier            = "Standard"
        name                = "fw-b"
        zones               = []
      }
    }
  }

  assert {
    condition     = azapi_update_resource.fw["fw_b"].body.properties.sku.tier == "Standard"
    error_message = "The merge writer must still carry sku_tier; it is not ForceNew and must remain changeable in place."
  }
}

run "sku_name_added_fails" {
  command = plan

  variables {
    firewalls = {
      fw_b = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = "AZFW_Hub"
        sku_tier            = "Standard"
        name                = "fw-b"
        zones               = []
      }
    }
  }

  expect_failures = [azapi_update_resource.fw]
}

run "zones_added_fails" {
  command = plan

  variables {
    firewalls = {
      fw_b = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = ""
        sku_tier            = "Standard"
        name                = "fw-b"
        zones               = [1, 2, 3]
      }
    }
  }

  expect_failures = [azapi_update_resource.fw]
}
