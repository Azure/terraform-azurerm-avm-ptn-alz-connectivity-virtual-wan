mock_provider "azapi" {}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_express_route_gateways = "Microsoft.Network/expressRouteGateways@2025-07-01"
  }
}

run "all_optionals_null" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-null"
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
      }
    }
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.allowNonVirtualWanTraffic == false
    error_message = "allowNonVirtualWanTraffic must reproduce AzureRM's schema default false (express_route_gateway_resource.go L74, sent unconditionally at L120)."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.autoScaleConfiguration.bounds.min == 1
    error_message = "autoScaleConfiguration.bounds.min must reproduce the module's scale_units default of 1 (sent unconditionally at L123)."
  }

  assert {
    condition     = !can(azapi_resource.this["gw_a"].body.properties.autoScaleConfiguration.bounds.max)
    error_message = "autoScaleConfiguration.bounds.max must be absent: AzureRM only ever sent bounds.min."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.virtualHub.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
    error_message = "virtualHub.id must carry the configured Virtual Hub ID (L126-L128)."
  }

  assert {
    condition     = !can(azapi_resource.this["gw_a"].body.properties.expressRouteConnections)
    error_message = "properties.expressRouteConnections must NEVER be declared by the gateway's full writer: the connections are owned by modules/expressroute-gateway-connection and a PUT carrying this array is a deletion."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].parent_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
    error_message = "parent_id must be rebuilt as /subscriptions/<sub from virtual_hub_id>/resourceGroups/<resource_group_name>."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].replace_triggers_external_values == null && lower(azapi_resource.this["gw_a"].body.properties.virtualHub.id) == lower(var.expressroute_gateways["gw_a"].virtual_hub_id)
    error_message = "replace_triggers_external_values must stay unset, and the merge writer's ForceNew precondition must hold on a create: the full writer's body hub ID has to equal the configured virtual_hub_id."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.properties.expressRouteConnections) && !can(azapi_update_resource.this["gw_a"].body.properties.virtualHub)
    error_message = "The merge writer must declare neither expressRouteConnections nor virtualHub: the first is owned elsewhere and the second is ForceNew, so AzureRM's Update could never send it."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.tags)
    error_message = "The merge writer must NOT carry a tags key in its body: a merge writer can never remove a tag (REG-1). Tags belong on azapi_resource_action.tags."
  }

  assert {
    condition     = azapi_resource_action.tags["gw_a"].body.properties.tags != null && length(azapi_resource_action.tags["gw_a"].body.properties.tags) == 0
    error_message = "With tags null the tag writer must PUT an empty map, never a null and never an omitted key: an omitted key would mean 'send no tags at all' on a PUT that replaces the whole set."
  }
}

run "all_optionals_set" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                          = "ergw-full"
        virtual_hub_id                = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
        location                      = "uksouth"
        resource_group_name           = "rg-test"
        tags                          = { env = "test", owner = "alz" }
        allow_non_virtual_wan_traffic = true
        scale_units                   = 10
      }
    }
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.allowNonVirtualWanTraffic == true
    error_message = "allowNonVirtualWanTraffic must carry the configured value."
  }

  assert {
    condition     = azapi_resource.this["gw_a"].body.properties.autoScaleConfiguration.bounds.min == 10
    error_message = "autoScaleConfiguration.bounds.min must carry the configured scale_units."
  }

  assert {
    condition     = tomap(azapi_resource.this["gw_a"].tags) == tomap({ env = "test", owner = "alz" })
    error_message = "tags must carry the configured map verbatim."
  }

  assert {
    condition     = !can(azapi_update_resource.this["gw_a"].body.tags)
    error_message = "The merge writer must NOT carry a tags key in its body: a merge writer can never remove a tag (REG-1)."
  }

  assert {
    condition     = tomap(azapi_resource_action.tags["gw_a"].body.properties.tags) == tomap({ env = "test", owner = "alz" })
    error_message = "The tag writer must carry the configured tags verbatim in body.properties.tags."
  }

  assert {
    condition     = azapi_update_resource.this["gw_a"].body.properties.autoScaleConfiguration.bounds.min == 10 && azapi_update_resource.this["gw_a"].body.properties.allowNonVirtualWanTraffic == true
    error_message = "The merge writer must carry every property AzureRM's Update could change (scale_units L187-L193, allow_non_virtual_wan_traffic L195-L197)."
  }

  assert {
    condition     = !can(azapi_resource.this["gw_a"].body.properties.expressRouteConnections)
    error_message = "properties.expressRouteConnections must stay absent regardless of inputs."
  }
}

run "multiple_gateways" {
  command = plan

  variables {
    expressroute_gateways = {
      gw_a = {
        name                = "ergw-a"
        virtual_hub_id      = "/subscriptions/11111111-1111-1111-1111-111111111111/resourceGroups/rg-a/providers/Microsoft.Network/virtualHubs/vhub-a"
        location            = "uksouth"
        resource_group_name = "rg-a"
        scale_units         = 2
      }
      gw_b = {
        name                = "ergw-b"
        virtual_hub_id      = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg-b/providers/Microsoft.Network/virtualHubs/vhub-b"
        location            = "ukwest"
        resource_group_name = "rg-b"
        scale_units         = 3
      }
    }
  }

  assert {
    condition     = azapi_resource.this["gw_a"].parent_id == "/subscriptions/11111111-1111-1111-1111-111111111111/resourceGroups/rg-a" && azapi_resource.this["gw_b"].parent_id == "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg-b"
    error_message = "Each gateway's parent_id must be rebuilt from its OWN virtual_hub_id and resource_group_name."
  }

  assert {
    condition     = length(azapi_resource.this) == 2 && length(azapi_update_resource.this) == 2
    error_message = "There must be exactly one merge writer per full writer."
  }

  assert {
    condition     = output.resource_object["gw_b"].scale_units == 3 && output.resource_object["gw_b"].resource_group == "rg-b"
    error_message = "resource_object must project scale_units and resource_group from CONFIGURATION, not from the computed .output."
  }

  assert {
    condition     = length(output.resource) == 2 && length(output.resource_id) == 2
    error_message = "resource and resource_id must stay LISTS with one element per gateway, as they were under azurerm."
  }
}

run "empty_map" {
  command = plan

  variables {
    expressroute_gateways = {}
  }

  assert {
    condition     = length(azapi_resource.this) == 0 && length(azapi_update_resource.this) == 0
    error_message = "An empty expressroute_gateways map must create no resources."
  }

  assert {
    condition     = length(output.resource) == 0 && length(output.resource_id) == 0 && length(output.resource_object) == 0
    error_message = "An empty expressroute_gateways map must produce empty outputs, not null."
  }
}
