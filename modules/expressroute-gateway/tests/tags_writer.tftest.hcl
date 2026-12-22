mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteGateways/ergw-tags"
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

run "tag_writer_exists_per_gateway" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-tags-a"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        tags                = { env = "test", owner = "alz" }
      }
      gw_b = {
        name                = "ergw-tags-b"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
      }
    }
  }

  assert {
    condition     = sort(keys(azapi_resource_action.tags)) == sort(keys(azapi_resource.this))
    error_message = "There must be exactly one tag writer per gateway, keyed identically to the full writer."
  }

  assert {
    condition     = tomap(azapi_resource_action.tags["gw_a"].body.properties.tags) == tomap({ env = "test", owner = "alz" })
    error_message = "The tag writer must carry the configured tags verbatim."
  }

  assert {
    condition     = azapi_resource_action.tags["gw_b"].body.properties.tags != null && length(azapi_resource_action.tags["gw_b"].body.properties.tags) == 0
    error_message = "A gateway with no tags must still PUT an empty map, never a null and never an omitted key."
  }

  assert {
    condition     = azapi_resource_action.tags["gw_a"].method == "PUT" && azapi_resource_action.tags["gw_a"].type == "Microsoft.Resources/tags@2021-04-01"
    error_message = "The tag writer must be a PUT against Microsoft.Resources/tags@2021-04-01: that is what replaces the whole tag set instead of merging into it."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.tags) && !can(azapi_update_resource.this["gw_b"].body.tags)
    error_message = "The merge writer must NOT carry a tags key in its body: a merge writer can never remove a tag (REG-1)."
  }
}

run "no_gateways_no_tag_writers" {
  command = plan

  variables {
    expressroute_gateways = {}
  }

  assert {
    condition     = length(azapi_resource_action.tags) == 0
    error_message = "With no gateways configured there must be no tag writers: the action's for_each is the gateway map itself."
  }
}

run "tag_writer_targets_the_full_writers_id" {
  command = apply

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-tags-a"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        tags                = { env = "test" }
      }
    }
  }

  assert {
    condition     = azapi_resource_action.tags["gw_a"].resource_id == "${azapi_resource.this["gw_a"].id}/providers/Microsoft.Resources/tags/default"
    error_message = "The tag writer must target the FULL writer's ARM id plus /providers/Microsoft.Resources/tags/default."
  }
}
