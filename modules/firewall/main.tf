resource "azapi_resource" "fw" {
  for_each = local.firewalls

  location  = each.value.location
  name      = each.value.name
  parent_id = local.firewall_parent_ids[each.key]
  type      = var.resource_types.network_azure_firewalls
  body      = local.firewall_bodies[each.key]
  ignore_body_changes = length(var.ignore_body_changes.network_azure_firewalls) > 0 ? (
    var.ignore_body_changes.network_azure_firewalls
  ) : null
  ignore_null_property   = true
  response_export_values = []
  retry                  = var.retry
  # tflint-ignore: avm_azapi_resource_tags_required // per-instance tags are part of the public API
  tags = local.firewall_tags[each.key]

  timeouts {
    create = local.timeouts.network_azure_firewalls.create
    delete = local.timeouts.network_azure_firewalls.delete
    read   = local.timeouts.network_azure_firewalls.read
    update = local.timeouts.network_azure_firewalls.update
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
  depends_on = [terraform_data.public_ip_mode]
}

resource "azapi_update_resource" "fw" {
  for_each = local.firewalls

  resource_id            = azapi_resource.fw[each.key].id
  type                   = var.resource_types.network_azure_firewalls
  body                   = local.firewall_update_bodies[each.key]
  response_export_values = []
  retry                  = var.retry

  timeouts {
    create = local.timeouts.network_azure_firewalls.create
    delete = local.timeouts.network_azure_firewalls.delete
    read   = local.timeouts.network_azure_firewalls.read
    update = local.timeouts.network_azure_firewalls.update
  }

  lifecycle {
    precondition {
      condition     = local.firewall_state_sku_names[each.key] == local.firewall_config_sku_names[each.key]
      error_message = "firewalls[\"${each.key}\"].sku_name cannot change in place: the live firewall was created with sku_name \"${coalesce(local.firewall_state_sku_names[each.key], "<absent>")}\" and the configuration now asks for \"${coalesce(local.firewall_config_sku_names[each.key], "<absent>")}\". AzureRM marked sku_name ForceNew (firewall_resource.go L73), so it would have REPLACED this resource -- destroying the firewall and every connection routed through it. AzAPI cannot replace on a body property, so this plan is failed instead. If you really intend the replacement, run terraform apply -replace='module.<path>.azapi_resource.fw[\"${each.key}\"]' deliberately, after confirming the outage is acceptable."
    }

    precondition {
      condition     = local.firewall_state_zones[each.key] == local.firewall_config_zones[each.key]
      error_message = "firewalls[\"${each.key}\"].zones cannot change in place: the live firewall was created in availability zones [${join(", ", sort(tolist(local.firewall_state_zones[each.key])))}] and the configuration now asks for [${join(", ", sort(tolist(local.firewall_config_zones[each.key])))}]. AzureRM marked zones ForceNew (firewall_resource.go L227, commonschema.ZonesMultipleOptionalForceNew), so it would have REPLACED this resource -- destroying the firewall and every connection routed through it. AzAPI cannot replace on a body property, so this plan is failed instead. If you really intend the replacement, run terraform apply -replace='module.<path>.azapi_resource.fw[\"${each.key}\"]' deliberately, after confirming the outage is acceptable."
    }
  }
}

resource "azapi_resource_action" "tags" {
  for_each = local.firewalls

  method      = "PUT"
  resource_id = "${azapi_resource.fw[each.key].id}/providers/Microsoft.Resources/tags/default"
  type        = "Microsoft.Resources/tags@2021-04-01"
  body = {
    properties = {
      tags = local.firewall_tags[each.key]
    }
  }
  response_export_values = []
  retry                  = var.retry

  depends_on = [azapi_update_resource.fw]
}

data "azapi_resource" "fw_hub_ip_addresses" {
  for_each = local.firewalls

  resource_id            = azapi_resource.fw[each.key].id
  type                   = var.resource_types.network_azure_firewalls
  response_export_values = ["properties.hubIPAddresses"]
}

resource "azapi_resource" "diagnostic_setting" {
  for_each = {
    for key, setting in local.flattened_diagnostic_settings : key => setting
    if !local.customer_mode[setting.virtual_hub_key]
  }

  name      = each.value.data.name != null ? each.value.data.name : "diag-${azapi_resource.fw[each.value.virtual_hub_key].name}"
  parent_id = azapi_resource.fw[each.value.virtual_hub_key].id
  type      = var.resource_types.insights_diagnostic_settings
  body      = local.diagnostic_setting_bodies[each.key]
  ignore_body_changes = length(var.ignore_body_changes.insights_diagnostic_settings) > 0 ? (
    var.ignore_body_changes.insights_diagnostic_settings
  ) : null
  ignore_null_property   = true
  response_export_values = []
  retry                  = var.retry

  timeouts {
    create = local.timeouts.insights_diagnostic_settings.create
    delete = local.timeouts.insights_diagnostic_settings.delete
    read   = local.timeouts.insights_diagnostic_settings.read
    update = local.timeouts.insights_diagnostic_settings.update
  }
}

moved {
  from = azurerm_firewall.fw
  to   = azapi_resource.fw
}

moved {
  from = azurerm_monitor_diagnostic_setting.this
  to   = azapi_resource.diagnostic_setting
}

data "azapi_client_config" "current" {
  count = length(local.requested_customer_firewalls) == 0 ? 0 : 1
}

data "azapi_resource_list" "firewalls" {
  count = length(local.requested_customer_firewalls) == 0 ? 0 : 1

  parent_id = "/subscriptions/${one(data.azapi_client_config.current).subscription_id}"
  type      = var.resource_types.network_azure_firewalls
  response_export_values = {
    firewalls = "value[].{id:id,name:name,properties:properties}"
  }
}

resource "terraform_data" "public_ip_mode" {
  for_each = local.all_firewalls

  input = local.customer_mode[each.key]

  lifecycle {
    # Keep only this state-only record immutable; the postcondition rejects rather than hides a mode edit.
    ignore_changes = [input]

    precondition {
      condition = !local.customer_mode[each.key] ? true : (
        local.existing_firewalls[each.key] == null ? true : local.existing_customer_mode[each.key]
      )
      error_message = "Firewall ${each.key}: changing between managed and customer public IP modes is not supported by normal apply. Keep the existing mode; cross-mode conversion requires a separately planned migration."
    }
    postcondition {
      condition     = self.output == local.customer_mode[each.key]
      error_message = "Firewall ${each.key}: the recorded public IP mode cannot change. Keep the existing managed/customer mode; removing the final customer IP or adding customer IPs to a managed firewall is not supported."
    }
  }
}

module "customer_firewalls" {
  source   = "../firewall-customer-ip"
  for_each = local.customer_firewalls

  ip_configurations = each.value.ip_configurations
  location          = each.value.location
  name              = each.value.name
  parent_id         = local.parent_ids[each.key]
  virtual_hub_id    = each.value.virtual_hub_id
  diagnostic_settings = {
    for key, setting in local.diagnostic_settings_v2 : key => setting
    if local.flattened_diagnostic_settings[key].virtual_hub_key == each.key
  }
  enable_telemetry    = var.enable_telemetry
  firewall_policy_id  = each.value.firewall_policy_id
  ignore_body_changes = var.ignore_body_changes
  resource_types      = var.resource_types
  retry               = var.retry
  sku_tier            = each.value.sku_tier
  tags                = each.value.tags
  timeouts            = var.timeouts
  zones               = each.value.zones

  depends_on = [terraform_data.public_ip_mode]
}
