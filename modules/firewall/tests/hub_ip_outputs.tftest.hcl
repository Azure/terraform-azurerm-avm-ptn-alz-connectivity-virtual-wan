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
              count = 2
              addresses = [
                { address = "20.90.1.10" },
                { address = "20.90.1.11" },
              ]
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
  firewalls = {
    fw_a = {
      virtual_hub_id       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
      location             = "uksouth"
      resource_group_name  = "rg-test"
      sku_tier             = "Standard"
      name                 = "fw-a"
      vhub_public_ip_count = "2"
    }
  }
}

run "hub_ip_outputs_resolve" {
  command = apply

  assert {
    condition     = data.azapi_resource.fw_hub_ip_addresses["fw_a"].resource_id == azapi_resource.fw["fw_a"].id
    error_message = "The hub IP data source must read the firewall's own resource ID."
  }

  assert {
    condition     = tolist(data.azapi_resource.fw_hub_ip_addresses["fw_a"].response_export_values) == tolist(["properties.hubIPAddresses"])
    error_message = "The hub IP data source must export only properties.hubIPAddresses."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].response_export_values != null && length(azapi_resource.fw["fw_a"].response_export_values) == 0
    error_message = "The full writer must declare response_export_values = [] -- present, per TFFR4 (Severity-MUST), and EMPTY. A non-empty export list on the writer is what caused the stale PUT; the data-source exemption does not extend to it."
  }

  assert {
    condition     = output.private_ip_address["fw_a"] == "10.100.0.68"
    error_message = "private_ip_address must carry properties.hubIPAddresses.privateIPAddress from the data source. ALZ consumers route on this value; null is a regression."
  }

  assert {
    condition     = output.private_ip_address["fw_a"] != null
    error_message = "private_ip_address must not be null on a healthy firewall."
  }

  assert {
    condition     = can(tostring(output.private_ip_address["fw_a"]))
    error_message = "private_ip_address must be a map of STRING, matching the azurerm Computed TypeString at FW L219-222."
  }

  assert {
    condition     = tolist(output.public_ip_addresses["fw_a"]) == tolist(["20.90.1.10", "20.90.1.11"])
    error_message = "public_ip_addresses must flatten properties.hubIPAddresses.publicIPs.addresses[*].address, in order. `tolist()` on both sides because a bare literal is a tuple."
  }

  assert {
    condition     = length(output.public_ip_addresses["fw_a"]) == 2
    error_message = "public_ip_addresses must contain one entry per ARM address object."
  }

  assert {
    condition     = can(tostring(output.public_ip_addresses["fw_a"][0]))
    error_message = "public_ip_addresses elements must be plain address STRINGS, matching the azurerm Computed TypeList of TypeString at FW L214-218."
  }

  assert {
    condition     = output.resource_object["fw_a"].virtual_hub[0].private_ip_address == "10.100.0.68"
    error_message = "resource_object.virtual_hub[0].private_ip_address must be populated again; modules/virtual-wan/outputs.tf reads it."
  }

  assert {
    condition     = tolist(output.resource_object["fw_a"].virtual_hub[0].public_ip_addresses) == tolist(["20.90.1.10", "20.90.1.11"])
    error_message = "resource_object.virtual_hub[0].public_ip_addresses must be populated again; modules/virtual-wan/outputs.tf reads it."
  }

  assert {
    condition     = output.resource_object["fw_a"].virtual_hub[0].public_ip_count == 2
    error_message = "public_ip_count must still be derived from configuration, not from the response."
  }
}

run "absent_hub_ip_addresses_degrade" {
  command = apply

  override_data {
    target = data.azapi_resource.fw_hub_ip_addresses["fw_a"]
    values = {
      output = {
        properties = {}
      }
    }
  }

  assert {
    condition     = output.private_ip_address["fw_a"] == null
    error_message = "An absent hubIPAddresses must yield null rather than failing the plan."
  }

  assert {
    condition     = length(output.public_ip_addresses["fw_a"]) == 0
    error_message = "An absent hubIPAddresses must yield an empty list, matching the nil slice azurerm's flattener produced (FW L799-820)."
  }
}

run "partial_hub_ip_addresses_degrade" {
  command = apply

  override_data {
    target = data.azapi_resource.fw_hub_ip_addresses["fw_a"]
    values = {
      output = {
        properties = {
          hubIPAddresses = {
            privateIPAddress = "10.100.0.68"
          }
        }
      }
    }
  }

  assert {
    condition     = output.private_ip_address["fw_a"] == "10.100.0.68"
    error_message = "A present privateIPAddress must be published even when publicIPs is absent."
  }

  assert {
    condition     = length(output.public_ip_addresses["fw_a"]) == 0
    error_message = "An absent publicIPs must yield an empty list, not an error."
  }
}
