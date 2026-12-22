mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-cascade"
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
  virtual_hubs = {
    hub_a = {
      name                                   = "vhub-cascade"
      location                               = "uksouth"
      resource_group_name                    = "rg-test"
      address_prefix                         = "10.0.0.0/23"
      virtual_wan_id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
      sku                                    = "Standard"
      hub_routing_preference                 = "ExpressRoute"
      virtual_router_auto_scale_min_capacity = 2
    }
  }

  resource_types = {
    network_virtual_hubs = null
  }
  ignore_body_changes = {
    network_virtual_hubs = []
  }
  retry = {
    error_message_regex  = null
    interval_seconds     = null
    max_interval_seconds = null
  }
  timeouts = {
    create = null
    read   = null
    update = null
    delete = null
  }
}

run "an_all_null_cascade_payload_lands_on_this_modules_own_defaults" {
  command = apply

  assert {
    condition = (
      azapi_resource.this["hub_a"].type == "Microsoft.Network/virtualHubs@2025-07-01" &&
      azapi_update_resource.this["hub_a"].type == "Microsoft.Network/virtualHubs@2025-07-01"
    )
    error_message = "A null resource_types leaf from the parent must resolve to this module's own declared API version on both writers."
  }

  assert {
    condition = (
      azapi_resource.this["hub_a"].timeouts.create == "60m" &&
      azapi_resource.this["hub_a"].timeouts.read == "5m" &&
      azapi_resource.this["hub_a"].timeouts.update == "60m" &&
      azapi_resource.this["hub_a"].timeouts.delete == "60m"
    )
    error_message = "A null timeouts payload from the parent must resolve to azurerm_virtual_hub's own 60m/5m/60m/60m, not to a null and not to the parent's value."
  }

  assert {
    condition     = azapi_resource.this["hub_a"].retry.error_message_regex != null
    error_message = "A null retry payload from the parent must not leave error_message_regex null; this module declares a default for it."
  }

  assert {
    condition = (
      length(azapi_resource.this["hub_a"].retry.error_message_regex) == 1 &&
      azapi_resource.this["hub_a"].retry.error_message_regex[0] == "ReferencedResourceNotProvisioned" &&
      azapi_resource.this["hub_a"].retry.interval_seconds == 10 &&
      azapi_resource.this["hub_a"].retry.max_interval_seconds == 180
    )
    error_message = "A null retry payload from the parent must resolve to this module's own retry defaults."
  }
}
