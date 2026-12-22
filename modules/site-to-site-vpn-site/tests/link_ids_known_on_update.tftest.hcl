mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/vpnsite-known"
    }
  }
}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_vpn_sites = "Microsoft.Network/vpnSites@2025-07-01"
  }

  vpn_sites = {
    site_a = {
      location            = "eastus"
      name                = "vpnsite-known"
      resource_group_name = "rg-test"
      virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
      tags                = { stage = "1" }
      links = [
        { name = "link-a" },
        { name = "link-b" },
      ]
    }
  }
}

run "create" {
  command = apply

  assert {
    condition     = length(output.links["site_a"]) == 2
    error_message = "The site must expose one link entry per configured link."
  }
}

run "tag_update_keeps_link_ids_known" {
  command = plan

  variables {
    vpn_sites = {
      site_a = {
        location            = "eastus"
        name                = "vpnsite-known"
        resource_group_name = "rg-test"
        virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        tags                = { stage = "2" }
        links = [
          { name = "link-a" },
          { name = "link-b" },
        ]
      }
    }
  }

  assert {
    condition     = output.links["site_a"][0].id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/vpnsite-known/vpnSiteLinks/link-a"
    error_message = "link-a's ID must be KNOWN at plan time on an update, and must be built deterministically from the site ID. An unknown ID here makes every downstream VPN connection plan a full PUT of its vpnLinkConnections list (observed in testing)."
  }

  assert {
    condition     = output.links["site_a"][1].id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/vpnsite-known/vpnSiteLinks/link-b"
    error_message = "link-b's ID must be KNOWN at plan time on an update."
  }

  assert {
    condition     = output.links["site_a"][0].name == "link-a" && output.links["site_a"][1].name == "link-b"
    error_message = "Link order must follow the CONFIGURED order: the parent module indexes this list positionally."
  }
}
