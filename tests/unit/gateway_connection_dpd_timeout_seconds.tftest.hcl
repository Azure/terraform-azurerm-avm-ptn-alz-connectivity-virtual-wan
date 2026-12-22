# Regression test for Azure/Azure-Landing-Zones#4092.

mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
    }
  }
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/gateway1/vpnConnections/connection1"
    }
  }
}

variables {
  vpn_site_connection = {
    connection1 = {
      name               = "connection1"
      remote_vpn_site_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/site1"
      vpn_gateway_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/gateway1"
      vpn_links = [
        {
          name                = "link1"
          vpn_site_link_id    = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/site1/vpnSiteLinks/link1"
          dpd_timeout_seconds = 30
        }
      ]
    }
  }
}

run "dpd_timeout_seconds_reaches_vpn_link" {
  command = apply

  module {
    source = "./modules/site-to-site-gateway-connection"
  }

  assert {
    condition     = azapi_resource.this["connection1"].body.properties.vpnLinkConnections[0].properties.dpdTimeoutSeconds == 30
    error_message = "dpd_timeout_seconds was not passed to properties.vpnLinkConnections[0].properties.dpdTimeoutSeconds in the AzAPI request body."
  }

  assert {
    condition     = output.resource_object["connection1"].link[0].dpd_timeout_seconds == 30
    error_message = "dpd_timeout_seconds must be readable back from the module's projected link output."
  }
  variables {
    location = "eastus"
  }
}

run "omitted_dpd_timeout_seconds_remains_null" {
  command = apply

  module {
    source = "./modules/site-to-site-gateway-connection"
  }

  variables {
    vpn_site_connection = {
      connection1 = {
        name               = "connection1"
        remote_vpn_site_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/site1"
        vpn_gateway_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/gateway1"
        vpn_links = [
          {
            name             = "link1"
            vpn_site_link_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/site1/vpnSiteLinks/link1"
          }
        ]
      }
    }
    location = "eastus"
  }

  assert {
    condition     = !can(azapi_resource.this["connection1"].body.properties.vpnLinkConnections[0].properties.dpdTimeoutSeconds)
    error_message = "dpdTimeoutSeconds must be absent from the request body when callers omit dpd_timeout_seconds, not sent as 0 or as an explicit null."
  }

  assert {
    condition     = length(azapi_resource.this["connection1"].body.properties.vpnLinkConnections) == 1
    error_message = "The configured link must still be present in the body; the absence assertion above is only meaningful if it is."
  }

  assert {
    condition     = output.resource_object["connection1"].link[0].dpd_timeout_seconds == null
    error_message = "dpd_timeout_seconds must remain null in the projected link output when callers omit it."
  }
}
