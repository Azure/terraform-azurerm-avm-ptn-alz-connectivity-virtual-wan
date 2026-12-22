mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-test/vpnConnections/conn-mock"
    }
  }
}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_vpn_gateways_vpn_connections = "Microsoft.Network/vpnGateways/vpnConnections@2025-07-01"
  }
  vpn_site_connection = {
    conn_a = {
      name               = "conn-retry"
      remote_vpn_site_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/vpnsite-test"
      vpn_gateway_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-test"
      vpn_links = [
        {
          name             = "linkconn-a"
          vpn_site_link_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnSites/vpnsite-test/vpnSiteLinks/link-a"
        }
      ]
    }
  }
}

run "genesis" {
  command = apply

  assert {
    condition     = azapi_resource.this["conn_a"].retry != null
    error_message = "The retry block must survive a real apply: it is the only mitigation for the parent-gateway 409 race."
  }
}

run "race_regexes_are_on_by_default" {
  command = plan

  assert {
    condition     = contains(azapi_resource.this["conn_a"].retry.error_message_regex, "AnotherOperationInProgress")
    error_message = "The default error_message_regex must retry AnotherOperationInProgress: that is the 409 a busy parent gateway returns."
  }

  assert {
    condition     = contains(azapi_resource.this["conn_a"].retry.error_message_regex, "(?s)OperationNotAllowed.*Updating")
    error_message = "The default error_message_regex must retry OperationNotAllowed-while-Updating, and the pattern must keep its (?s) prefix. Without (?s) it cannot match a real ARM error -- see the regex_actually_matches_a_real_arm_409 run."
  }

  assert {
    condition     = contains(azapi_resource.this["conn_a"].retry.error_message_regex, "ReferencedResourceNotProvisioned")
    error_message = "ReferencedResourceNotProvisioned must survive: the 409 mitigation is additive, not a replacement."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].retry.interval_seconds == 10 && azapi_resource.this["conn_a"].retry.max_interval_seconds == 180
    error_message = "The retry backoff must stay 10s base / 180s cap, matching the provider defaults the module deliberately restates."
  }
}

run "regex_actually_matches_a_real_arm_409" {
  command = plan

  assert {
    condition     = anytrue([for p in azapi_resource.this["conn_a"].retry.error_message_regex : can(regex(p, "PUT https://management.azure.com/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-test/vpnConnections/conn-retry\n--------------------------------------------------------------------------------\nRESPONSE 409: 409 Conflict\nERROR CODE: AnotherOperationInProgress\n--------------------------------------------------------------------------------\n{\n  \"error\": {\n    \"code\": \"AnotherOperationInProgress\",\n    \"message\": \"Another operation on this or dependent resource is in progress.\"\n  }\n}\n--------------------------------------------------------------------------------\n"))])
    error_message = "No configured pattern matches a real AnotherOperationInProgress 409. The retry is inert and the race is unmitigated."
  }

  assert {
    condition     = anytrue([for p in azapi_resource.this["conn_a"].retry.error_message_regex : can(regex(p, "PUT https://management.azure.com/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/vpnGateways/vpngw-test/vpnConnections/conn-retry\n--------------------------------------------------------------------------------\nRESPONSE 409: 409 Conflict\nERROR CODE: OperationNotAllowed\n--------------------------------------------------------------------------------\n{\n  \"error\": {\n    \"code\": \"OperationNotAllowed\",\n    \"message\": \"Operation 'PUT' is not allowed on resource 'conn-retry' since it is in 'Updating' provisioningState.\"\n  }\n}\n--------------------------------------------------------------------------------\n"))])
    error_message = "No configured pattern matches a real OperationNotAllowed-while-Updating 409. This is what happens if the (?s) prefix is removed: the pattern still compiles, still looks right, and never fires."
  }

  assert {
    condition     = !can(regex("OperationNotAllowed.*Updating", "RESPONSE 409: 409 Conflict\nERROR CODE: OperationNotAllowed\n----\n{\n  \"error\": {\n    \"code\": \"OperationNotAllowed\",\n    \"message\": \"Operation 'PUT' is not allowed on resource '${azapi_resource.this["conn_a"].name}' since it is in 'Updating' provisioningState.\"\n  }\n}\n"))
    error_message = "The original literal pattern unexpectedly MATCHED. azcore's multi-line rendering is the premise for the (?s) prefix; if that changed, re-derive the defaults in variables.tf."
  }
}

run "consumer_override_replaces_the_list_and_drops_the_mitigation" {
  command = plan

  variables {
    retry = {
      error_message_regex = ["SomethingElseEntirely"]
    }
  }

  assert {
    condition     = azapi_resource.this["conn_a"].retry.error_message_regex == tolist(["SomethingElseEntirely"])
    error_message = "var.retry.error_message_regex must replace the default list wholesale. If this now unions in the race patterns, update the variable description in variables.tf: it documents the override as lossy."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].retry.interval_seconds == 10 && azapi_resource.this["conn_a"].retry.max_interval_seconds == 180
    error_message = "Overriding only error_message_regex must leave the backoff defaults intact."
  }
}
