data "azapi_resource" "existing_p2s_gateway" {
  for_each = local.p2s_gateways != null ? local.p2s_gateways : {}

  resource_id      = "${local.p2s_gateway_parent_ids[each.key]}/providers/Microsoft.Network/p2sVpnGateways/${each.value.name}"
  type             = var.resource_types.network_p2s_vpn_gateways
  ignore_not_found = true
  response_export_values = [
    "properties.p2SConnectionConfigurations",
  ]
}

resource "azapi_resource" "p2s_gateway_vpn_server_configuration" {
  for_each = local.p2s_gateway_vpn_server_configurations != null ? local.p2s_gateway_vpn_server_configurations : {}

  location               = module.virtual_hubs.location[each.value.virtual_hub_key]
  name                   = each.value.name
  parent_id              = local.p2s_gateway_vpn_server_configuration_parent_ids[each.key]
  type                   = var.resource_types.network_vpn_server_configurations
  body                   = local.p2s_gateway_vpn_server_configuration_bodies[each.key]
  ignore_body_changes    = length(var.ignore_body_changes.network_vpn_server_configurations) > 0 ? var.ignore_body_changes.network_vpn_server_configurations : null
  ignore_null_property   = true
  response_export_values = []
  retry                  = local.retry
  sensitive_body = length(local.p2s_gateway_vpn_server_configuration_client_root_certificates[each.key]) > 0 ? {
    properties = { vpnClientRootCertificates = local.p2s_gateway_vpn_server_configuration_client_root_certificates[each.key] }
  } : null
  # tflint-ignore: avm_azapi_resource_tags_required // per-instance tags are part of the public API
  tags = each.value.tags

  timeouts {
    create = local.timeouts.network_vpn_server_configurations.create
    delete = local.timeouts.network_vpn_server_configurations.delete
    read   = local.timeouts.network_vpn_server_configurations.read
    update = local.timeouts.network_vpn_server_configurations.update
  }

  lifecycle {
    ignore_changes = [
      body,
      identity,
      ignore_body_changes,
      ignore_casing,
      ignore_missing_property,
      ignore_null_property,
      ignore_other_items_in_list,
      list_unique_id_property,
      locks,
      response_export_values,
      schema_validation_enabled,
      sensitive_body,
      sensitive_body_version,
      tags,
      type,
      update_headers,
      update_query_parameters,
    ]
  }
}

resource "azapi_update_resource" "p2s_gateway_vpn_server_configuration" {
  for_each = local.p2s_gateway_vpn_server_configurations != null ? local.p2s_gateway_vpn_server_configurations : {}

  resource_id            = azapi_resource.p2s_gateway_vpn_server_configuration[each.key].id
  type                   = var.resource_types.network_vpn_server_configurations
  body                   = local.p2s_gateway_vpn_server_configuration_update_bodies[each.key]
  response_export_values = []
  retry                  = local.retry
  sensitive_body = length(local.p2s_gateway_vpn_server_configuration_client_root_certificates[each.key]) > 0 ? {
    properties = { vpnClientRootCertificates = local.p2s_gateway_vpn_server_configuration_client_root_certificates[each.key] }
  } : null

  timeouts {
    create = local.timeouts.network_vpn_server_configurations.update
    read   = local.timeouts.network_vpn_server_configurations.read
    update = local.timeouts.network_vpn_server_configurations.update
  }
}

resource "azapi_resource_action" "p2s_gateway_vpn_server_configuration_tags" {
  for_each = local.p2s_gateway_vpn_server_configurations != null ? local.p2s_gateway_vpn_server_configurations : {}

  method      = "PUT"
  resource_id = "${azapi_resource.p2s_gateway_vpn_server_configuration[each.key].id}/providers/Microsoft.Resources/tags/default"
  type        = "Microsoft.Resources/tags@2021-04-01"
  body = {
    properties = {
      tags = try(each.value.tags, null) != null ? each.value.tags : {}
    }
  }
  response_export_values = []
  retry                  = local.retry

  depends_on = [azapi_update_resource.p2s_gateway_vpn_server_configuration]
}

resource "azapi_resource" "p2s_gateway" {
  for_each = local.p2s_gateways != null ? local.p2s_gateways : {}

  location             = module.virtual_hubs.location[each.value.virtual_hub_key]
  name                 = each.value.name
  parent_id            = local.p2s_gateway_parent_ids[each.key]
  type                 = var.resource_types.network_p2s_vpn_gateways
  body                 = local.p2s_gateway_bodies[each.key]
  ignore_body_changes  = length(var.ignore_body_changes.network_p2s_vpn_gateways) > 0 ? var.ignore_body_changes.network_p2s_vpn_gateways : null
  ignore_null_property = true
  replace_triggers_refs = [
    "properties.isRoutingPreferenceInternet",
    "properties.virtualHub.id",
    "properties.vpnServerConfiguration.id",
  ]
  response_export_values = []
  retry                  = local.retry
  # tflint-ignore: avm_azapi_resource_tags_required // per-instance tags are part of the public API
  tags = each.value.tags

  timeouts {
    create = local.timeouts.network_p2s_vpn_gateways.create
    delete = local.timeouts.network_p2s_vpn_gateways.delete
    read   = local.timeouts.network_p2s_vpn_gateways.read
    update = local.timeouts.network_p2s_vpn_gateways.update
  }
}

moved {
  from = azurerm_vpn_server_configuration.p2s_gateway_vpn_server_configuration
  to   = azapi_resource.p2s_gateway_vpn_server_configuration
}

moved {
  from = azurerm_point_to_site_vpn_gateway.p2s_gateway
  to   = azapi_resource.p2s_gateway
}
