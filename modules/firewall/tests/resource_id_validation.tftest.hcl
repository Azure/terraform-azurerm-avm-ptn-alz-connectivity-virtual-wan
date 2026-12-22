mock_provider "azapi" {}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    insights_diagnostic_settings = "Microsoft.Insights/diagnosticSettings@2021-05-01-preview"
    network_azure_firewalls      = "Microsoft.Network/azureFirewalls@2025-07-01"
  }
}

run "valid_hub_id_passes" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-valid"
      }
    }
  }

  assert {
    condition     = length(azapi_resource.fw) == 1
    error_message = "A well-formed, resource-group-scoped virtualHubs ID must pass validation and plan one firewall."
  }
}

run "lowercased_hub_id_passes" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourcegroups/rg-hub/providers/microsoft.network/virtualhubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-lower"
      }
    }
  }

  assert {
    condition     = length(azapi_resource.fw) == 1
    error_message = "A lowercased virtualHubs ID must still pass: ARM IDs are case-insensitive and parse_resource_id compares the type with EqualFold."
  }
}

run "null_firewalls_passes" {
  command = plan

  variables {
    firewalls = null
  }

  assert {
    condition     = length(azapi_resource.fw) == 0
    error_message = "A null `firewalls` map must short-circuit the resource ID validation and create nothing."
  }
}

run "empty_firewalls_passes" {
  command = plan

  variables {
    firewalls = {}
  }

  assert {
    condition     = length(azapi_resource.fw) == 0
    error_message = "An empty `firewalls` map must pass the resource ID validation and create nothing."
  }
}

run "malformed_hub_id_fails" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "not-a-resource-id"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-bad"
      }
    }
  }

  expect_failures = [var.firewalls]
}

run "wrong_resource_type_hub_id_fails" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualNetworks/vnet-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-wrongtype"
      }
    }
  }

  expect_failures = [var.firewalls]
}

run "management_group_scoped_hub_id_fails" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/providers/Microsoft.Management/managementGroups/mg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-mgscope"
      }
    }
  }

  expect_failures = [var.firewalls]
}

run "one_bad_entry_among_many_fails" {
  command = plan

  variables {
    firewalls = {
      fw_good = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-a"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-a"
      }
      fw_bad = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Network/virtualHubs/vhub-b"
        location            = "ukwest"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-b"
      }
    }
  }

  expect_failures = [var.firewalls]
}
