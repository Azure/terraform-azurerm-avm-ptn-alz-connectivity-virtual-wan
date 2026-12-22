mock_provider "azapi" {}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_vpn_sites = "Microsoft.Network/vpnSites@2025-07-01"
  }
}

run "valid_wan_id_passes" {
  command = plan

  variables {
    vpn_sites = {
      site_a = {
        location            = "eastus"
        name                = "vpnsite-valid"
        resource_group_name = "rg-test"
        virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-wan/providers/Microsoft.Network/virtualWans/vwan-test"
        links = [
          {
            name = "link-a"
          }
        ]
      }
    }
  }

  assert {
    condition     = azapi_resource.this["site_a"].parent_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
    error_message = "A valid WAN ID must pass validation and still feed the parent_id reconstruction that the validation exists to protect."
  }
}

run "lowercased_wan_id_passes" {
  command = plan

  variables {
    vpn_sites = {
      site_a = {
        location            = "eastus"
        name                = "vpnsite-lower"
        resource_group_name = "rg-test"
        virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourcegroups/rg-wan/providers/microsoft.network/virtualwans/vwan-test"
        links = [
          {
            name = "link-a"
          }
        ]
      }
    }
  }

  assert {
    condition     = length(azapi_resource.this) == 1
    error_message = "A lowercased virtualWans ID must still pass: ARM IDs are case-insensitive."
  }
}

run "null_sites_passes" {
  command = plan

  variables {
    vpn_sites = null
  }

  assert {
    condition     = length(azapi_resource.this) == 0
    error_message = "A null `vpn_sites` map must short-circuit the resource ID validation and create nothing."
  }
}

run "empty_sites_passes" {
  command = plan

  variables {
    vpn_sites = {}
  }

  assert {
    condition     = length(azapi_resource.this) == 0
    error_message = "An empty `vpn_sites` map must pass the resource ID validation and create nothing."
  }
}

run "malformed_wan_id_fails" {
  command = plan

  variables {
    vpn_sites = {
      site_a = {
        location            = "eastus"
        name                = "vpnsite-bad"
        resource_group_name = "rg-test"
        virtual_wan_id      = "not-a-resource-id"
        links = [
          {
            name = "link-a"
          }
        ]
      }
    }
  }

  expect_failures = [var.vpn_sites]
}

run "wrong_resource_type_wan_id_fails" {
  command = plan

  variables {
    vpn_sites = {
      site_a = {
        location            = "eastus"
        name                = "vpnsite-wrongtype"
        resource_group_name = "rg-test"
        virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-wan/providers/Microsoft.Network/virtualHubs/vhub-test"
        links = [
          {
            name = "link-a"
          }
        ]
      }
    }
  }

  expect_failures = [var.vpn_sites]
}

run "management_group_scoped_wan_id_fails" {
  command = plan

  variables {
    vpn_sites = {
      site_a = {
        location            = "eastus"
        name                = "vpnsite-mgscope"
        resource_group_name = "rg-test"
        virtual_wan_id      = "/providers/Microsoft.Management/managementGroups/mg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        links = [
          {
            name = "link-a"
          }
        ]
      }
    }
  }

  expect_failures = [var.vpn_sites]
}

run "one_bad_entry_among_many_fails" {
  command = plan

  variables {
    vpn_sites = {
      site_good = {
        location            = "eastus"
        name                = "vpnsite-a"
        resource_group_name = "rg-test"
        virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-wan/providers/Microsoft.Network/virtualWans/vwan-a"
        links = [
          {
            name = "link-a"
          }
        ]
      }
      site_bad = {
        location            = "westus"
        name                = "vpnsite-b"
        resource_group_name = "rg-test"
        virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Network/virtualWans/vwan-b"
        links = [
          {
            name = "link-b"
          }
        ]
      }
    }
  }

  expect_failures = [var.vpn_sites]
}
