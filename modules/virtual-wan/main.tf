data "azapi_client_config" "current" {}

resource "azapi_resource" "rg" {
  count = var.create_resource_group ? 1 : 0

  location               = var.location
  name                   = var.resource_group_name
  parent_id              = "/subscriptions/${data.azapi_client_config.current.subscription_id}"
  type                   = var.resource_types.resources_resource_groups
  ignore_body_changes    = length(var.ignore_body_changes.resources_resource_groups) > 0 ? var.ignore_body_changes.resources_resource_groups : null
  ignore_null_property   = true
  response_export_values = []
  retry                  = local.retry
  # tflint-ignore: avm_azapi_resource_tags_required // per-instance tags are part of the public API
  tags = try(merge(var.resource_group_tags, var.tags), var.tags)

  timeouts {
    create = local.timeouts.resources_resource_groups.create
    delete = local.timeouts.resources_resource_groups.delete
    read   = local.timeouts.resources_resource_groups.read
    update = local.timeouts.resources_resource_groups.update
  }
}

resource "azapi_resource" "virtual_wan" {
  count = local.create_virtual_wan ? 1 : 0

  location  = var.location
  name      = var.virtual_wan_name
  parent_id = local.resource_group_resource_id
  type      = var.resource_types.network_virtual_wans
  body = {
    properties = {
      allowBranchToBranchTraffic     = var.allow_branch_to_branch_traffic
      disableVpnEncryption           = var.disable_vpn_encryption
      office365LocalBreakoutCategory = var.office365_local_breakout_category
      type                           = var.type
    }
  }
  ignore_body_changes       = length(var.ignore_body_changes.network_virtual_wans) > 0 ? var.ignore_body_changes.network_virtual_wans : null
  ignore_null_property      = true
  response_export_values    = []
  retry                     = local.retry
  schema_validation_enabled = false
  # tflint-ignore: avm_azapi_resource_tags_required // per-instance tags are part of the public API
  tags = merge(var.tags != null ? var.tags : {}, var.virtual_wan_tags)

  timeouts {
    create = local.timeouts.network_virtual_wans.create
    delete = local.timeouts.network_virtual_wans.delete
    read   = local.timeouts.network_virtual_wans.read
    update = local.timeouts.network_virtual_wans.update
  }
}

module "virtual_hubs" {
  source = "../virtual-hub"

  enable_telemetry    = var.enable_telemetry
  ignore_body_changes = var.ignore_body_changes.network_virtual_hubs
  location            = var.location
  resource_types      = var.resource_types.network_virtual_hubs
  retry               = var.retry
  tags_depends_on     = compact([for value in values(var.firewalls) : value.firewall_policy_id])
  timeouts            = var.timeouts
  virtual_hubs = {
    for key, value in local.virtual_hubs : key => {
      name                                   = value.name
      location                               = value.location
      resource_group_name                    = value.resource_group_name
      address_prefix                         = value.address_prefix
      virtual_wan_id                         = local.effective_virtual_wan_id
      hub_routing_preference                 = value.hub_routing_preference
      sku                                    = value.sku
      tags                                   = value.tags
      virtual_router_auto_scale_min_capacity = value.virtual_router_auto_scale_min_capacity
    }
  }
}

resource "azapi_resource" "virtual_hub_route_table" {
  for_each = var.virtual_hub_route_tables

  name                   = each.value.name
  parent_id              = module.virtual_hubs.resource_id[each.value.virtual_hub_key]
  type                   = var.resource_types.network_virtual_hubs_hub_route_tables
  body                   = local.virtual_hub_route_table_bodies[each.key]
  ignore_body_changes    = length(var.ignore_body_changes.network_virtual_hubs_hub_route_tables) > 0 ? var.ignore_body_changes.network_virtual_hubs_hub_route_tables : null
  ignore_null_property   = true
  response_export_values = []
  retry                  = local.retry

  timeouts {
    create = local.timeouts.network_virtual_hubs_hub_route_tables.create
    delete = local.timeouts.network_virtual_hubs_hub_route_tables.delete
    read   = local.timeouts.network_virtual_hubs_hub_route_tables.read
    update = local.timeouts.network_virtual_hubs_hub_route_tables.update
  }
}

moved {
  from = azurerm_virtual_wan.virtual_wan
  to   = azapi_resource.virtual_wan
}

moved {
  from = azurerm_resource_group.rg
  to   = azapi_resource.rg
}

moved {
  from = azurerm_virtual_hub_route_table.virtual_hub_route_table
  to   = azapi_resource.virtual_hub_route_table
}
