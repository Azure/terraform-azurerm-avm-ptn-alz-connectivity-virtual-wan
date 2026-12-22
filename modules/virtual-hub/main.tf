data "azapi_client_config" "current" {}

resource "azapi_resource" "this" {
  for_each = local.virtual_hubs

  location               = each.value.location
  name                   = each.value.name
  parent_id              = "/subscriptions/${data.azapi_client_config.current.subscription_id}/resourceGroups/${each.value.resource_group_name}"
  type                   = var.resource_types.network_virtual_hubs
  body                   = local.virtual_hub_bodies[each.key]
  ignore_body_changes    = length(var.ignore_body_changes.network_virtual_hubs) > 0 ? var.ignore_body_changes.network_virtual_hubs : null
  ignore_null_property   = true
  response_export_values = []
  retry                  = var.retry
  # tflint-ignore: avm_azapi_resource_tags_required // per-instance tags are part of the public API
  tags = each.value.tags != null ? each.value.tags : {}

  timeouts {
    create = var.timeouts.create
    delete = var.timeouts.delete
    read   = var.timeouts.read
    update = var.timeouts.update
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

resource "azapi_update_resource" "this" {
  for_each = local.virtual_hubs

  resource_id            = azapi_resource.this[each.key].id
  type                   = var.resource_types.network_virtual_hubs
  body                   = local.virtual_hub_update_bodies[each.key]
  response_export_values = []
  retry                  = var.retry

  timeouts {
    create = var.timeouts.create
    delete = var.timeouts.delete
    read   = var.timeouts.read
    update = var.timeouts.update
  }

  lifecycle {
    precondition {
      condition     = try(azapi_resource.this[each.key].body.properties.addressPrefix, null) == try(local.virtual_hub_bodies[each.key].properties.addressPrefix, null)
      error_message = "virtual_hubs[\"${each.key}\"].address_prefix cannot change in place: it is ForceNew on azurerm_virtual_hub (virtual_hub_resource.go L69) and AzureRM would have REPLACED this resource, destroying its connections, gateways and route tables. The azapi full writer ignores `body`, so this change would otherwise be a silent no-op. Restore the original address prefix, or, if replacement is genuinely intended, request it deliberately with `terraform apply -replace='...azapi_resource.this[\"${each.key}\"]'`."
    }

    precondition {
      condition     = try(azapi_resource.this[each.key].body.properties.sku, null) == try(local.virtual_hub_bodies[each.key].properties.sku, null)
      error_message = "virtual_hubs[\"${each.key}\"].sku cannot change in place: it is ForceNew on azurerm_virtual_hub (virtual_hub_resource.go L82) and AzureRM would have REPLACED this resource, destroying its connections, gateways and route tables. The azapi full writer ignores `body`, so this change would otherwise be a silent no-op. Restore the original SKU, or, if replacement is genuinely intended, request it deliberately with `terraform apply -replace='...azapi_resource.this[\"${each.key}\"]'`."
    }

    precondition {
      condition     = try(lower(azapi_resource.this[each.key].body.properties.virtualWan.id), null) == try(lower(local.virtual_hub_bodies[each.key].properties.virtualWan.id), null)
      error_message = "virtual_hubs[\"${each.key}\"].virtual_wan_id cannot change in place: it is ForceNew on azurerm_virtual_hub (virtual_hub_resource.go L92) and AzureRM would have REPLACED this resource, destroying its connections, gateways and route tables. The azapi full writer ignores `body`, so this change would otherwise be a silent no-op. Restore the original Virtual WAN ID, or, if replacement is genuinely intended, request it deliberately with `terraform apply -replace='...azapi_resource.this[\"${each.key}\"]'`."
    }
  }
}

resource "azapi_resource_action" "tags" {
  for_each = local.virtual_hubs

  method      = "PUT"
  resource_id = "${azapi_resource.this[each.key].id}/providers/Microsoft.Resources/tags/default"
  type        = "Microsoft.Resources/tags@2021-04-01"
  body = {
    properties = {
      tags = each.value.tags != null ? each.value.tags : {}
    }
  }
  response_export_values = []
  retry                  = var.retry

  depends_on = [azapi_update_resource.this, var.tags_depends_on]
}

moved {
  from = azurerm_virtual_hub.virtual_hub
  to   = azapi_resource.this
}
