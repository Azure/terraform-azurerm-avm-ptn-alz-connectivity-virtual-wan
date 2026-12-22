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
  resource_types = {
    insights_diagnostic_settings = "Microsoft.Insights/diagnosticSettings@2021-05-01-preview"
    network_azure_firewalls      = "Microsoft.Network/azureFirewalls@2025-07-01"
  }
}

run "tag_writer_exists_per_firewall" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-tags-a"
        tags                = { env = "test", owner = "alz" }
      }
      fw_b = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-tags-b"
        tags                = null
      }
    }
  }

  assert {
    condition     = sort(keys(azapi_resource_action.tags)) == sort(keys(azapi_resource.fw))
    error_message = "There must be exactly one tag writer per firewall, keyed identically to the full writer."
  }

  assert {
    condition     = tomap(azapi_resource_action.tags["fw_a"].body.properties.tags) == tomap({ env = "test", owner = "alz" })
    error_message = "The tag writer must carry the configured tags verbatim."
  }

  assert {
    condition     = azapi_resource_action.tags["fw_b"].body.properties.tags != null && length(azapi_resource_action.tags["fw_b"].body.properties.tags) == 0
    error_message = "A firewall with null tags must still PUT an empty map, never a null and never an omitted key."
  }

  assert {
    condition     = azapi_resource_action.tags["fw_a"].method == "PUT" && azapi_resource_action.tags["fw_a"].type == "Microsoft.Resources/tags@2021-04-01"
    error_message = "The tag writer must be a PUT against Microsoft.Resources/tags@2021-04-01: that is what replaces the whole tag set instead of merging into it."
  }

  assert {
    condition     = !can(azapi_update_resource.fw["fw_a"].body.tags) && !can(azapi_update_resource.fw["fw_b"].body.tags)
    error_message = "The merge writer must NOT carry a tags key in its body: a merge writer can never remove a tag (REG-1)."
  }
}

run "no_firewalls_no_tag_writers" {
  command = plan

  variables {
    firewalls = {}
  }

  assert {
    condition     = length(azapi_resource_action.tags) == 0
    error_message = "With no firewalls configured there must be no tag writers: the action's for_each is the firewall map itself."
  }
}

run "tag_writer_targets_the_full_writers_id" {
  command = apply

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-tags-a"
        tags                = { env = "test" }
      }
    }
  }

  assert {
    condition     = azapi_resource_action.tags["fw_a"].resource_id == "${azapi_resource.fw["fw_a"].id}/providers/Microsoft.Resources/tags/default"
    error_message = "The tag writer must target the FULL writer's ARM id plus /providers/Microsoft.Resources/tags/default."
  }
}
