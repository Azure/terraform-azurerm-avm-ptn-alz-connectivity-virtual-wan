locals {
  p2s_gateway_parent_ids = {
    for key, value in(local.p2s_gateways != null ? local.p2s_gateways : {}) :
    key => "/subscriptions/${data.azapi_client_config.current.subscription_id}/resourceGroups/${module.virtual_hubs.resource_group_name[value.virtual_hub_key]}"
  }
  p2s_gateway_vpn_server_configuration_parent_ids = {
    for key, value in(local.p2s_gateway_vpn_server_configurations != null ? local.p2s_gateway_vpn_server_configurations : {}) :
    key => "/subscriptions/${data.azapi_client_config.current.subscription_id}/resourceGroups/${module.virtual_hubs.resource_group_name[value.virtual_hub_key]}"
  }

  p2s_gateway_vpn_server_configuration_bodies = {
    for key, value in(local.p2s_gateway_vpn_server_configurations != null ? local.p2s_gateway_vpn_server_configurations : {}) : key => {
      properties = {
        vpnAuthenticationTypes = value.vpn_authentication_types
        aadAuthenticationParameters = try(value.azure_active_directory_authentication, null) != null ? {
          aadAudience = value.azure_active_directory_authentication.audience
          aadIssuer   = value.azure_active_directory_authentication.issuer
          aadTenant   = value.azure_active_directory_authentication.tenant
        } : null
        vpnClientRootCertificates = try(value.client_root_certificate, null) != null ? [
          { name = value.client_root_certificate.name }
        ] : []
        vpnClientRevokedCertificates = []
        vpnClientIpsecPolicies       = []
        vpnProtocols                 = []
      }
    }
  }

  p2s_gateway_vpn_server_configuration_client_root_certificates = {
    for key, value in(local.p2s_gateway_vpn_server_configurations != null ? local.p2s_gateway_vpn_server_configurations : {}) : key => (
      try(value.client_root_certificate, null) != null ? [
        {
          name           = value.client_root_certificate.name
          publicCertData = value.client_root_certificate.public_cert_data
        }
      ] : []
    )
  }

  p2s_gateway_vpn_server_configuration_update_bodies = {
    for key, value in(local.p2s_gateway_vpn_server_configurations != null ? local.p2s_gateway_vpn_server_configurations : {}) : key => merge(
      {
        properties = {
          vpnAuthenticationTypes = value.vpn_authentication_types
          aadAuthenticationParameters = try(value.azure_active_directory_authentication, null) != null ? {
            aadAudience = value.azure_active_directory_authentication.audience
            aadIssuer   = value.azure_active_directory_authentication.issuer
            aadTenant   = value.azure_active_directory_authentication.tenant
          } : null
          vpnClientRootCertificates = try(value.client_root_certificate, null) != null ? [
            { name = value.client_root_certificate.name }
          ] : []
        }
      },
    )
  }

  # tflint-ignore: terraform_unused_declarations // documents the ignore_changes list below
  vpn_server_configuration_full_writer_ignored_attributes = [
    "body",
    "identity",
    "ignore_body_changes",
    "ignore_casing",
    "ignore_missing_property",
    "ignore_null_property",
    "ignore_other_items_in_list",
    "list_unique_id_property",
    "locks",
    "response_export_values",
    "schema_validation_enabled",
    "sensitive_body",
    "sensitive_body_version",
    "tags",
    "type",
    "update_headers",
    "update_query_parameters",
  ]

  p2s_gateway_existing_routing_configurations = {
    for key, value in(local.p2s_gateways != null ? local.p2s_gateways : {}) : key => try(
      one([
        for configuration in try(data.azapi_resource.existing_p2s_gateway[key].output.properties.p2SConnectionConfigurations, []) :
        configuration.properties.routingConfiguration
        if configuration.name == value.connection_configuration.name && try(configuration.properties.routingConfiguration, null) != null
      ]),
      null,
    )
  }
  p2s_gateway_preserved_routing_configurations = {
    for key, routing_configuration in local.p2s_gateway_existing_routing_configurations : key => routing_configuration != null ? merge(
      routing_configuration,
      try(routing_configuration.vnetRoutes, null) != null ? {
        vnetRoutes = {
          for property, property_value in routing_configuration.vnetRoutes : property => property_value
          if property != "bgpConnections"
        }
      } : {},
    ) : null
  }

  p2s_gateway_bodies = {
    for key, value in(local.p2s_gateways != null ? local.p2s_gateways : {}) : key => {
      properties = merge(
        {
          isRoutingPreferenceInternet = false
          p2SConnectionConfigurations = [
            {
              name = value.connection_configuration.name
              properties = merge(
                {
                  vpnClientAddressPool   = { addressPrefixes = value.connection_configuration.vpn_client_address_pool.address_prefixes }
                  enableInternetSecurity = false
                },
                local.p2s_gateway_preserved_routing_configurations[key] != null ? {
                  routingConfiguration = local.p2s_gateway_preserved_routing_configurations[key]
                } : {},
              )
            }
          ]
          vpnServerConfiguration = { id = azapi_resource.p2s_gateway_vpn_server_configuration[value.p2s_gateway_vpn_server_configuration_key].id }
          virtualHub             = { id = module.virtual_hubs.resource[value.virtual_hub_key].id }
          vpnGatewayScaleUnit    = value.scale_unit
        },
        length(try(value.dns_servers, null) != null ? value.dns_servers : []) > 0 ? {
          customDnsServers = value.dns_servers
        } : {},
      )
    }
  }
}
