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
            privateIPAddress = "10.100.0.68"
            publicIPs = {
              count     = 1
              addresses = [{ address = "20.90.1.10" }]
            }
          }
        }
      }
    }
  }
}

variables {
  enable_telemetry = false
  location         = "eastus"
  firewalls = {
    fw_a = {
      virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
      location            = "uksouth"
      resource_group_name = "rg-test"
      sku_tier            = "Standard"
      name                = "fw-a"
    }
  }

  diagnostic_settings = {
    fw_a = {
      to_law = {
        workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.OperationalInsights/workspaces/law-test"
      }
    }
  }

  resource_types = {
    insights_diagnostic_settings = null
    network_azure_firewalls      = null
  }
  ignore_body_changes = {
    insights_diagnostic_settings = []
    network_azure_firewalls      = []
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
      azapi_resource.fw["fw_a"].type == "Microsoft.Network/azureFirewalls@2025-07-01" &&
      azapi_update_resource.fw["fw_a"].type == "Microsoft.Network/azureFirewalls@2025-07-01" &&
      azapi_resource.diagnostic_setting["fw_a-to_law"].type == "Microsoft.Insights/diagnosticSettings@2021-05-01-preview"
    )
    error_message = "A null resource_types leaf from the parent must resolve to this module's own declared API versions on all three writers."
  }

  assert {
    condition = (
      azapi_resource.fw["fw_a"].timeouts.create == "90m" &&
      azapi_resource.fw["fw_a"].timeouts.read == "5m" &&
      azapi_resource.fw["fw_a"].timeouts.update == "90m" &&
      azapi_resource.fw["fw_a"].timeouts.delete == "90m" &&
      azapi_update_resource.fw["fw_a"].timeouts.create == "90m" &&
      azapi_update_resource.fw["fw_a"].timeouts.read == "5m" &&
      azapi_update_resource.fw["fw_a"].timeouts.update == "90m" &&
      azapi_update_resource.fw["fw_a"].timeouts.delete == "90m"
    )
    error_message = "A null timeouts payload must resolve to azurerm_firewall's own 90m/5m/90m/90m on both firewall writers."
  }

  assert {
    condition = (
      azapi_resource.diagnostic_setting["fw_a-to_law"].timeouts.create == "30m" &&
      azapi_resource.diagnostic_setting["fw_a-to_law"].timeouts.read == "5m" &&
      azapi_resource.diagnostic_setting["fw_a-to_law"].timeouts.update == "30m" &&
      azapi_resource.diagnostic_setting["fw_a-to_law"].timeouts.delete == "60m"
    )
    error_message = "A null timeouts payload must resolve to the diagnostic setting's own 30m/5m/30m/60m, not to the firewall's 90m and not to a blanket value."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].retry.error_message_regex != null
    error_message = "A null retry payload from the parent must not leave error_message_regex null."
  }

  assert {
    condition = (
      length(azapi_resource.fw["fw_a"].retry.error_message_regex) == 1 &&
      azapi_resource.fw["fw_a"].retry.error_message_regex[0] == "ReferencedResourceNotProvisioned" &&
      azapi_resource.fw["fw_a"].retry.interval_seconds == 10 &&
      azapi_resource.fw["fw_a"].retry.max_interval_seconds == 180
    )
    error_message = "A null retry payload from the parent must resolve to this module's own retry defaults."
  }
}

run "a_set_timeout_overrides_every_per_resource_fallback" {
  command = apply

  variables {
    timeouts = {
      create = "11m"
      read   = null
      update = null
      delete = null
    }
  }

  assert {
    condition = (
      azapi_resource.fw["fw_a"].timeouts.create == "11m" &&
      azapi_update_resource.fw["fw_a"].timeouts.create == "11m" &&
      azapi_resource.diagnostic_setting["fw_a-to_law"].timeouts.create == "11m"
    )
    error_message = "A consumer-set timeouts.create must override the per-resource fallback on every resource in the module."
  }

  assert {
    condition = (
      azapi_resource.fw["fw_a"].timeouts.delete == "90m" &&
      azapi_resource.diagnostic_setting["fw_a-to_law"].timeouts.delete == "60m"
    )
    error_message = "Setting one timeouts attribute must not disturb the per-resource fallbacks for the others."
  }
}
