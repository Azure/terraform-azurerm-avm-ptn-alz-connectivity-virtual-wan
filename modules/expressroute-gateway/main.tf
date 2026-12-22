resource "azapi_resource" "this" {
  for_each = local.expressroute_gateways

  location               = each.value.location
  name                   = each.value.name
  parent_id              = local.expressroute_gateway_parent_ids[each.key]
  type                   = var.resource_types.network_express_route_gateways
  body                   = local.expressroute_gateway_bodies[each.key]
  ignore_body_changes    = length(var.ignore_body_changes.network_express_route_gateways) > 0 ? var.ignore_body_changes.network_express_route_gateways : null
  ignore_null_property   = true
  response_export_values = []
  retry                  = var.retry
  # tflint-ignore: avm_azapi_resource_tags_required // per-instance tags are part of the public API
  tags = try(each.value.tags, {})

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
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
  for_each = local.expressroute_gateways

  resource_id = azapi_resource.this[each.key].id
  type        = var.resource_types.network_express_route_gateways
  body = {
    properties = {
      allowNonVirtualWanTraffic = try(each.value.allow_non_virtual_wan_traffic, null) != null ? each.value.allow_non_virtual_wan_traffic : false
      autoScaleConfiguration = {
        bounds = {
          min = try(each.value.scale_units, null) != null ? each.value.scale_units : 1
        }
      }
    }
  }
  response_export_values = []
  retry                  = var.retry

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }

  lifecycle {
    precondition {
      condition     = lower(try(azapi_resource.this[each.key].body.properties.virtualHub.id, "")) == lower(try(each.value.virtual_hub_id, ""))
      error_message = "expressroute_gateways[\"${each.key}\"].virtual_hub_id cannot be changed in place: this gateway holds \"${try(azapi_resource.this[each.key].body.properties.virtualHub.id, "<absent>")}\" in its create-/import-time body and the configuration now asks for \"${try(each.value.virtual_hub_id, "<absent>")}\". azurerm_express_route_gateway marked virtual_hub_id ForceNew (express_route_gateway_resource.go L61), so AzureRM would have REPLACED this resource -- destroying every ExpressRoute connection attached to it, which this module does not own. Terraform will not do that implicitly here. If you really mean it, use -replace deliberately on the gateway's azapi_resource.this[\"${each.key}\"] address, after confirming the connections owned by modules/expressroute-gateway-connection can be rebuilt."
    }
  }
}

resource "azapi_resource_action" "tags" {
  for_each = local.expressroute_gateways

  method      = "PUT"
  resource_id = "${azapi_resource.this[each.key].id}/providers/Microsoft.Resources/tags/default"
  type        = "Microsoft.Resources/tags@2021-04-01"
  body = {
    properties = {
      tags = try(each.value.tags, null) != null ? each.value.tags : {}
    }
  }
  response_export_values = []
  retry                  = var.retry

  depends_on = [azapi_update_resource.this]
}

moved {
  from = azurerm_express_route_gateway.express_route_gateway
  to   = azapi_resource.this
}
