mock_provider "azapi" {}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_virtual_hubs = "Microsoft.Network/virtualHubs@2025-07-01"
  }
}

run "all_optionals_null" {
  command = plan

  variables {
    virtual_hubs = {
      hub_a = {
        name                                   = "vhub-null"
        location                               = "uksouth"
        resource_group_name                    = "rg-test"
        address_prefix                         = "10.0.0.0/23"
        virtual_wan_id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        tags                                   = null
        sku                                    = null
        hub_routing_preference                 = null
        virtual_router_auto_scale_min_capacity = null
      }
    }
  }

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.allowBranchToBranchTraffic == false
    error_message = "allowBranchToBranchTraffic must reproduce AzureRM's unexposed schema default false."
  }

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.hubRoutingPreference == "ExpressRoute"
    error_message = "hubRoutingPreference must be present and default to ExpressRoute."
  }

  assert {
    condition     = !can(azapi_resource.this["hub_a"].body.properties.routeTable)
    error_message = "routeTable must be absent: expandVirtualHubRoute returns nil for empty input and the field is omitempty."
  }

  assert {
    condition     = !can(azapi_resource.this["hub_a"].body.properties.sku)
    error_message = "sku must be absent when null, matching AzureRM's d.GetOk guard."
  }

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.addressPrefix == "10.0.0.0/23"
    error_message = "addressPrefix must carry the configured value."
  }

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.virtualWan.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
    error_message = "virtualWan must be a SubResource object carrying the configured Virtual WAN ID."
  }

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.virtualRouterAutoScaleConfiguration.minCapacity == 2
    error_message = "virtualRouterAutoScaleConfiguration.minCapacity must default to 2."
  }

  assert {
    condition     = length(azapi_resource.this["hub_a"].tags) == 0
    error_message = "tags must be an empty map, not null, matching tags.Expand's never-nil pointer."
  }

  assert {
    condition     = endswith(azapi_resource.this["hub_a"].parent_id, "/resourceGroups/rg-test")
    error_message = "parent_id must be the resource group resource ID built from resource_group_name."
  }

  assert {
    condition     = !can(azapi_update_resource.this["hub_a"].body.properties.allowBranchToBranchTraffic)
    error_message = "the day-2 merge body must NOT carry allowBranchToBranchTraffic: AzureRM's update guarded it on d.HasChange, which no module variable could ever trip."
  }

  assert {
    condition     = !can(azapi_update_resource.this["hub_a"].body.properties.routeTable)
    error_message = "the day-2 merge body must NOT carry routeTable."
  }

  assert {
    condition     = !can(azapi_update_resource.this["hub_a"].body.properties.addressPrefix) && !can(azapi_update_resource.this["hub_a"].body.properties.virtualWan)
    error_message = "the day-2 merge body must NOT carry ForceNew properties."
  }

  assert {
    condition     = azapi_update_resource.this["hub_a"].body.properties.hubRoutingPreference == "ExpressRoute"
    error_message = "the day-2 merge body must carry hubRoutingPreference (azurerm update L285)."
  }

  assert {
    condition     = !can(azapi_update_resource.this["hub_a"].body.tags)
    error_message = "the day-2 merge body must NOT carry a tags key: a merge writer can never remove a tag (REG-1). Tags belong on azapi_resource_action.tags."
  }

  assert {
    condition     = azapi_resource_action.tags["hub_a"].body.properties.tags != null && length(azapi_resource_action.tags["hub_a"].body.properties.tags) == 0
    error_message = "the tag writer must PUT an empty map rather than a null or an omitted key (azurerm update L289)."
  }
}

run "all_optionals_set" {
  command = plan

  variables {
    virtual_hubs = {
      hub_a = {
        name                                   = "vhub-full"
        location                               = "uksouth"
        resource_group_name                    = "rg-test"
        address_prefix                         = "10.1.0.0/23"
        virtual_wan_id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        tags                                   = { env = "test", owner = "alz" }
        sku                                    = "Standard"
        hub_routing_preference                 = "ASPath"
        virtual_router_auto_scale_min_capacity = 3
      }
    }
  }

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.sku == "Standard"
    error_message = "sku must be emitted when set."
  }

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.hubRoutingPreference == "ASPath"
    error_message = "hubRoutingPreference must carry the configured value."
  }

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.virtualRouterAutoScaleConfiguration.minCapacity == 3
    error_message = "virtualRouterAutoScaleConfiguration.minCapacity must carry the configured value."
  }

  assert {
    condition     = tomap(azapi_resource.this["hub_a"].tags) == tomap({ env = "test", owner = "alz" })
    error_message = "tags must carry the configured map verbatim."
  }

  assert {
    condition     = azapi_resource.this["hub_a"].body.properties.allowBranchToBranchTraffic == false
    error_message = "allowBranchToBranchTraffic must stay at AzureRM's schema default even when every exposed optional is set."
  }

  assert {
    condition     = !can(azapi_resource.this["hub_a"].body.properties.routeTable)
    error_message = "routeTable must stay absent even when every exposed optional is set."
  }

  assert {
    condition     = !can(azapi_resource.this["hub_a"].body.properties.virtualHubRouteTableV2s) && !can(azapi_resource.this["hub_a"].body.properties.azureFirewall) && !can(azapi_resource.this["hub_a"].body.properties.vpnGateway) && !can(azapi_resource.this["hub_a"].body.properties.expressRouteGateway)
    error_message = "the full writer must declare none of the hub's child collections or back-references; the create-only lifecycle is what protects them."
  }

  assert {
    condition     = !can(azapi_update_resource.this["hub_a"].body.tags)
    error_message = "the day-2 merge body must NOT carry a tags key: a merge writer can never remove a tag (REG-1)."
  }

  assert {
    condition     = tomap(azapi_resource_action.tags["hub_a"].body.properties.tags) == tomap({ env = "test", owner = "alz" })
    error_message = "the tag writer must carry the configured tag map."
  }

  assert {
    condition     = !can(azapi_update_resource.this["hub_a"].body.properties.sku)
    error_message = "sku is ForceNew on azurerm_virtual_hub and must never appear in the day-2 merge body."
  }
}

run "auto_scale_min_capacity_zero" {
  command = plan

  variables {
    virtual_hubs = {
      hub_a = {
        name                                   = "vhub-zero"
        location                               = "uksouth"
        resource_group_name                    = "rg-test"
        address_prefix                         = "10.2.0.0/23"
        virtual_wan_id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        virtual_router_auto_scale_min_capacity = 0
      }
    }
  }

  assert {
    condition     = !can(azapi_resource.this["hub_a"].body.properties.virtualRouterAutoScaleConfiguration)
    error_message = "a min capacity of 0 must omit virtualRouterAutoScaleConfiguration entirely, matching d.GetOk's zero-value semantics on an int."
  }

  assert {
    condition     = !can(azapi_update_resource.this["hub_a"].body.properties.virtualRouterAutoScaleConfiguration)
    error_message = "a min capacity of 0 must omit virtualRouterAutoScaleConfiguration from the day-2 merge body too."
  }
}

run "empty_map" {
  command = plan

  variables {
    virtual_hubs = {}
  }

  assert {
    condition     = length(azapi_resource.this) == 0
    error_message = "An empty virtual_hubs map must create no full writers."
  }

  assert {
    condition     = length(azapi_update_resource.this) == 0
    error_message = "An empty virtual_hubs map must create no merge writers."
  }

  assert {
    condition     = length(output.resource_id) == 0
    error_message = "An empty virtual_hubs map must produce empty outputs rather than failing."
  }
}
