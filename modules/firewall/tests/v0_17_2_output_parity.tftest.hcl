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
  enable_telemetry    = false
  location            = "eastus"
  diagnostic_settings = {}
}

run "v0_17_2_names_and_container_types" {
  command = apply

  variables {
    firewalls = {
      hub_uksouth = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-uksouth"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "afw-uksouth"
      }
      hub_ukwest = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-ukwest"
        location            = "ukwest"
        resource_group_name = "rg-test"
        sku_tier            = "Premium"
        name                = "afw-ukwest"
      }
    }
  }

  assert {
    condition     = tolist(sort(keys(output.resource))) == tolist(["hub_uksouth", "hub_ukwest"])
    error_message = "output.resource must be keyed by the var.firewalls keys, as azurerm_firewall.fw was at v0.17.2 -- not by the Azure resource name."
  }

  assert {
    condition     = length(output.resource) == 2
    error_message = "output.resource must carry one entry per firewall."
  }

  assert {
    condition     = tolist(sort(keys(output.resource_ids))) == tolist(["hub_uksouth", "hub_ukwest"]) && can(tostring(output.resource_ids["hub_uksouth"]))
    error_message = "resource_ids must remain map(string) keyed by the var.firewalls keys."
  }

  assert {
    condition     = output.resource_names["hub_uksouth"] == "afw-uksouth" && output.resource_names["hub_ukwest"] == "afw-ukwest"
    error_message = "resource_names must remain map(string) of the Azure resource names, keyed by the var.firewalls keys."
  }

  assert {
    condition     = length(output.resource_id) == 2 && can(tostring(output.resource_id[0]))
    error_message = "resource_id must remain a LIST of id strings (v0.17.2 shape), despite the singular name."
  }

  assert {
    condition     = tolist(sort(output.azure_firewall_resource_names)) == tolist(["afw-uksouth", "afw-ukwest"])
    error_message = "azure_firewall_resource_names must remain a LIST of names (v0.17.2 shape)."
  }

  assert {
    condition     = tolist(sort(keys(output.private_ip_address))) == tolist(["hub_uksouth", "hub_ukwest"]) && can(tostring(output.private_ip_address["hub_uksouth"]))
    error_message = "private_ip_address must remain map(string), keyed by the var.firewalls keys."
  }

  assert {
    condition     = can(tostring(output.public_ip_addresses["hub_uksouth"][0]))
    error_message = "public_ip_addresses must remain map(list(string)) -- bare address strings, not ARM's {address = ...} objects."
  }

  assert {
    condition     = length(output.resource_object["hub_uksouth"].virtual_hub) == 1
    error_message = "resource_object.virtual_hub must keep azurerm's one-element block shape; modules/virtual-wan/outputs.tf indexes it at [0]."
  }

  assert {
    condition     = output.resource_object["hub_uksouth"].id == output.resource_ids["hub_uksouth"] && output.resource_object["hub_uksouth"].name == "afw-uksouth"
    error_message = "resource_object entries must still carry `id` and `name` alongside `virtual_hub`."
  }

  assert {
    condition     = length(output.diagnostic_settings_resource_ids) == 0
    error_message = "diagnostic_settings_resource_ids must be an empty MAP when there are no diagnostic settings; v0.17.2 never guarded it and never returned null."
  }
}

run "resource_element_type_divergence_from_azurerm" {
  command = apply

  variables {
    firewalls = {
      hub_uksouth = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-uksouth"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "afw-uksouth"
        tags                = { env = "test" }
      }
    }
  }

  assert {
    condition = alltrue([
      can(output.resource["hub_uksouth"].id),
      can(output.resource["hub_uksouth"].name),
      can(output.resource["hub_uksouth"].location),
      can(output.resource["hub_uksouth"].tags),
    ])
    error_message = "The azurerm/azapi intersection -- id, name, location, tags -- must survive on output.resource elements. Losing one of these breaks every v0.17.2 consumer, not just the deep ones."
  }

  assert {
    condition     = output.resource["hub_uksouth"].name == "afw-uksouth" && output.resource["hub_uksouth"].location == "uksouth"
    error_message = "The surviving members must carry real values, not just resolve."
  }

  assert {
    condition = alltrue([
      !can(output.resource["hub_uksouth"].sku_name),
      !can(output.resource["hub_uksouth"].sku_tier),
      !can(output.resource["hub_uksouth"].firewall_policy_id),
      !can(output.resource["hub_uksouth"].virtual_hub),
      !can(output.resource["hub_uksouth"].ip_configuration),
      !can(output.resource["hub_uksouth"].threat_intel_mode),
      !can(output.resource["hub_uksouth"].dns_servers),
      !can(output.resource["hub_uksouth"].resource_group_name),
    ])
    error_message = "These azurerm_firewall members are expected to be ABSENT on the azapi element type. If one came back, the documented divergence boundary is stale -- update the comment in this file and the description on output \"resource\" together."
  }

  assert {
    condition     = output.resource["hub_uksouth"].body.properties.sku.tier == "Standard" && output.resource["hub_uksouth"].type == "Microsoft.Network/azureFirewalls@2025-07-01"
    error_message = "The azapi element type must expose `.body` and `.type`; these are where the members lost from the azurerm schema now live."
  }
}

run "v0_17_2_null_input_contract" {
  command = apply

  variables {
    firewalls = null
  }

  assert {
    condition = alltrue([
      output.private_ip_address == null,
      output.public_ip_addresses == null,
      output.resource_ids == null,
      output.resource_names == null,
    ])
    error_message = "private_ip_address, public_ip_addresses, resource_ids and resource_names must still collapse to null on a null input. v0.17.2 returned null, not {}; changing them to {} is a silent breaking change for any consumer branching on null."
  }

  assert {
    condition = alltrue([
      output.resource != null,
      output.resource_object != null,
      output.azure_firewall_resource_names != null,
      output.resource_id != null,
    ])
    error_message = "resource, resource_object, azure_firewall_resource_names and resource_id must NEVER be null -- v0.17.2 gave them empty-collection false branches ([] or {}), not null. `value = azapi_resource.fw` relies on local.firewalls mapping a null var to {}; if that local ever stops guarding, this fires."
  }

  assert {
    condition = alltrue([
      length(output.resource) == 0,
      length(output.resource_object) == 0,
      length(output.azure_firewall_resource_names) == 0,
      length(output.resource_id) == 0,
    ])
    error_message = "resource, resource_object, azure_firewall_resource_names and resource_id must collapse to EMPTY collections on a null input."
  }

  assert {
    condition     = output.diagnostic_settings_resource_ids != null && length(output.diagnostic_settings_resource_ids) == 0
    error_message = "diagnostic_settings_resource_ids was never guarded at v0.17.2 and must stay an empty map on a null input."
  }

  assert {
    condition     = length(azapi_resource.fw) == 0 && length(azapi_update_resource.fw) == 0 && length(data.azapi_resource.fw_hub_ip_addresses) == 0
    error_message = "A null var.firewalls must create nothing at all; local.firewalls is what makes the dropped conditional in output \"resource\" safe."
  }
}

run "v0_17_2_empty_map_input_contract" {
  command = apply

  variables {
    firewalls = {}
  }

  assert {
    condition = alltrue([
      output.private_ip_address != null,
      output.public_ip_addresses != null,
      output.resource_ids != null,
      output.resource_names != null,
    ])
    error_message = "An EMPTY MAP takes the true branch, so these outputs must be {} -- not the null an explicit null input yields. The asymmetry is v0.17.2 behaviour and consumers of the default path depend on the {} side of it."
  }

  assert {
    condition = alltrue([
      length(output.private_ip_address) == 0,
      length(output.public_ip_addresses) == 0,
      length(output.resource_ids) == 0,
      length(output.resource_names) == 0,
    ])
    error_message = "On an empty firewalls map these outputs must be empty maps."
  }

  assert {
    condition     = output.resource != null && length(output.resource) == 0
    error_message = "An empty firewalls map must yield an empty resource map."
  }
}
