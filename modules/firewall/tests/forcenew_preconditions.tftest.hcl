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
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = "AZFW_Hub"
        sku_tier            = "Standard"
        name                = "fw-a"
        zones               = [1, 2, 3]
      }
    }
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].body.properties.sku.name == "AZFW_Hub"
    error_message = "Genesis must put sku.name in fw_a's body, otherwise every later run compares null against null and passes vacuously."
  }

  assert {
    condition     = toset([for z in azapi_resource.fw["fw_a"].body.zones : tostring(z)]) == toset(["1", "2", "3"])
    error_message = "Genesis must put the TOP-LEVEL zones member in fw_a's body (not under properties), otherwise the zones guard compares empty set against empty set and passes vacuously."
  }
}

run "unchanged_passes" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = "AZFW_Hub"
        sku_tier            = "Standard"
        name                = "fw-a"
        zones               = [1, 2, 3]
      }
    }
  }

  assert {
    condition     = azapi_update_resource.fw["fw_a"].body.properties.sku.tier == "Standard"
    error_message = "The merge writer must still carry sku_tier; it is not ForceNew and must remain changeable in place."
  }
}

run "sku_tier_change_passes" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = "AZFW_Hub"
        sku_tier            = "Premium"
        name                = "fw-a"
        zones               = [1, 2, 3]
      }
    }
  }

  assert {
    condition     = azapi_update_resource.fw["fw_a"].body.properties.sku.tier == "Premium"
    error_message = "Changing sku_tier must reach the merge writer and must not trip the sku_name guard."
  }
}

run "virtual_hub_change_passes" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-OTHER"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = "AZFW_Hub"
        sku_tier            = "Standard"
        name                = "fw-a"
        zones               = [1, 2, 3]
      }
    }
  }

  assert {
    condition     = azapi_update_resource.fw["fw_a"].body.properties.virtualHub.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-OTHER"
    error_message = "virtual_hub_id is NOT ForceNew in AzureRM and must stay changeable in place; a precondition on it would break a supported operation."
  }
}

run "sku_name_case_only_passes" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = "azfw_hub"
        sku_tier            = "Standard"
        name                = "fw-a"
        zones               = [1, 2, 3]
      }
    }
  }
}

run "zones_reordered_passes" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = "AZFW_Hub"
        sku_tier            = "Standard"
        name                = "fw-a"
        zones               = [3, 2, 1, 1]
      }
    }
  }
}

run "sku_name_changed_fails" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = "AZFW_VNet"
        sku_tier            = "Standard"
        name                = "fw-a"
        zones               = [1, 2, 3]
      }
    }
  }

  expect_failures = [azapi_update_resource.fw]
}

run "sku_name_removed_fails" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = ""
        sku_tier            = "Standard"
        name                = "fw-a"
        zones               = [1, 2, 3]
      }
    }
  }

  expect_failures = [azapi_update_resource.fw]
}

run "zones_changed_fails" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = "AZFW_Hub"
        sku_tier            = "Standard"
        name                = "fw-a"
        zones               = [1, 2]
      }
    }
  }

  expect_failures = [azapi_update_resource.fw]
}

run "zones_removed_fails" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_name            = "AZFW_Hub"
        sku_tier            = "Standard"
        name                = "fw-a"
        zones               = []
      }
    }
  }

  expect_failures = [azapi_update_resource.fw]
}
