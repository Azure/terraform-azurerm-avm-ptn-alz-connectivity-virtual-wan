# Create a vpn site. Sites represent the Physical locations (On-Premises) you wish to connect.

resource "azapi_resource" "this" {
  for_each = local.vpn_sites

  location             = each.value.location
  name                 = each.value.name
  parent_id            = local.vpn_site_parent_ids[each.key]
  type                 = var.resource_types.network_vpn_sites
  body                 = local.vpn_site_bodies[each.key]
  ignore_body_changes  = length(var.ignore_body_changes.network_vpn_sites) > 0 ? var.ignore_body_changes.network_vpn_sites : null
  ignore_null_property = true
  replace_triggers_refs = [
    "properties.virtualWan.id",
  ]
  response_export_values = []
  retry                  = var.retry
  # tflint-ignore: avm_azapi_resource_tags_required // per-instance tags are part of the public API
  tags = try(each.value.tags, {})

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [local.timeouts]

    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }
}

moved {
  from = azurerm_vpn_site.vpn_site
  to   = azapi_resource.this
}
