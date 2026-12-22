mock_provider "azapi" {}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_express_route_gateways_express_route_connections = "Microsoft.Network/expressRouteGateways/expressRouteConnections@2025-07-01"
  }
}

run "all_optionals_null" {
  command = plan

  variables {
    er_circuit_connections = {
      conn_a = {
        name                             = "erconn-null"
        express_route_gateway_id         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteGateways/ergw-test"
        express_route_circuit_peering_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteCircuits/erc-test/peerings/AzurePrivatePeering"
      }
    }
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.enableInternetSecurity == false
    error_message = "enableInternetSecurity must reproduce AzureRM's schema default false."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.routingWeight == 0
    error_message = "routingWeight must reproduce AzureRM's schema default 0."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.expressRouteGatewayBypass == false
    error_message = "expressRouteGatewayBypass must stay the inert literal false. Honouring express_route_gateway_bypass_enabled is a behaviour change for live connections and needs its own decision."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.routingConfiguration.associatedRouteTable == null && azapi_resource.this["conn_a"].body.properties.routingConfiguration.inboundRouteMap == null && azapi_resource.this["conn_a"].body.properties.routingConfiguration.outboundRouteMap == null && azapi_resource.this["conn_a"].body.properties.routingConfiguration.propagatedRouteTables == null
    error_message = "routingConfiguration must reduce to the empty struct when routing is null: the AzureRM expander returned an empty struct, never nil."
  }

  assert {
    condition     = !can(azapi_resource.this["conn_a"].body.properties.authorizationKey)
    error_message = "authorizationKey must be absent when unset: AzureRM guarded it on d.GetOk."
  }
}

run "routing_set_children_null" {
  command = plan

  variables {
    er_circuit_connections = {
      conn_a = {
        name                             = "erconn-partial"
        express_route_gateway_id         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteGateways/ergw-test"
        express_route_circuit_peering_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteCircuits/erc-test/peerings/AzurePrivatePeering"
        routing = {
          associated_route_table_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/hubRouteTables/defaultRouteTable"
        }
      }
    }
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.routingConfiguration.associatedRouteTable.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/hubRouteTables/defaultRouteTable"
    error_message = "associatedRouteTable must carry the configured route table ID."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.routingConfiguration.propagatedRouteTables == null
    error_message = "propagatedRouteTables must be null, and so pruned from the request, when propagated_route_table is null."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.routingConfiguration.inboundRouteMap == null && azapi_resource.this["conn_a"].body.properties.routingConfiguration.outboundRouteMap == null
    error_message = "The route maps must be null, and so pruned from the request, when unset: the expander guards each on a non-empty string."
  }
}

run "propagated_route_table_null_lists" {
  command = plan

  variables {
    er_circuit_connections = {
      conn_a = {
        name                             = "erconn-null-lists"
        express_route_gateway_id         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteGateways/ergw-test"
        express_route_circuit_peering_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteCircuits/erc-test/peerings/AzurePrivatePeering"
        routing = {
          associated_route_table_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/hubRouteTables/defaultRouteTable"
          propagated_route_table    = {}
        }
      }
    }
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.routingConfiguration.propagatedRouteTables != null && azapi_resource.this["conn_a"].body.properties.routingConfiguration.propagatedRouteTables.labels == null && azapi_resource.this["conn_a"].body.properties.routingConfiguration.propagatedRouteTables.ids == null
    error_message = "propagatedRouteTables must survive as an object whose children are both null, so the request carries `propagatedRouteTables: {}`: the expander guards labels and ids each on a non-empty length."
  }
}

run "all_optionals_set" {
  command = plan

  variables {
    er_circuit_connections = {
      conn_a = {
        name                                 = "erconn-full"
        express_route_gateway_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteGateways/ergw-test"
        express_route_circuit_peering_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/expressRouteCircuits/erc-test/peerings/AzurePrivatePeering"
        authorization_key                    = "placeholder-not-a-secret"
        enable_internet_security             = true
        express_route_gateway_bypass_enabled = true
        routing_weight                       = 7
        routing = {
          associated_route_table_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/hubRouteTables/defaultRouteTable"
          inbound_route_map_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/routeMaps/rm-in"
          outbound_route_map_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/routeMaps/rm-out"
          propagated_route_table = {
            route_table_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/hubRouteTables/noneRouteTable"]
            labels          = ["default"]
          }
        }
      }
    }
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.enableInternetSecurity == true && azapi_resource.this["conn_a"].body.properties.routingWeight == 7
    error_message = "enableInternetSecurity and routingWeight must carry the configured values."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.expressRouteGatewayBypass == false
    error_message = "expressRouteGatewayBypass must remain false even when express_route_gateway_bypass_enabled is set to true. The input is documented-but-inert and wiring it up is a behaviour change for existing connections."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.authorizationKey == "placeholder-not-a-secret"
    error_message = "authorizationKey must be emitted when set to a non-empty value."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.routingConfiguration.inboundRouteMap.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/routeMaps/rm-in"
    error_message = "inboundRouteMap must be wired: this module, unlike the s2s connection module, has always supported it."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.routingConfiguration.propagatedRouteTables.ids[0].id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test/hubRouteTables/noneRouteTable"
    error_message = "propagatedRouteTables.ids must wrap each route table ID in a SubResource object."
  }

  assert {
    condition     = azapi_resource.this["conn_a"].body.properties.routingConfiguration.propagatedRouteTables.labels == tolist(["default"])
    error_message = "propagatedRouteTables.labels must carry the configured labels verbatim."
  }
}

run "empty_map" {
  command = plan

  variables {
    er_circuit_connections = {}
  }

  assert {
    condition     = length(azapi_resource.this) == 0
    error_message = "An empty er_circuit_connections map must create no resources."
  }
}
