locals {
  virtual_hubs = var.virtual_hubs != null ? var.virtual_hubs : {}
}

locals {
  virtual_hub_bodies = {
    for key, value in local.virtual_hubs : key => {
      properties = merge(
        {
          allowBranchToBranchTraffic = false

          hubRoutingPreference = value.hub_routing_preference
        },

        value.address_prefix != null && value.address_prefix != "" ? {
          addressPrefix = value.address_prefix
        } : {},

        value.sku != null && value.sku != "" ? {
          sku = value.sku
        } : {},

        value.virtual_wan_id != null && value.virtual_wan_id != "" ? {
          virtualWan = { id = value.virtual_wan_id }
        } : {},

        value.virtual_router_auto_scale_min_capacity != null && value.virtual_router_auto_scale_min_capacity != 0 ? {
          virtualRouterAutoScaleConfiguration = {
            minCapacity = value.virtual_router_auto_scale_min_capacity
          }
        } : {},
      )
    }
  }

  virtual_hub_update_bodies = {
    for key, value in local.virtual_hubs : key => {
      properties = merge(
        { hubRoutingPreference = value.hub_routing_preference },
        value.virtual_router_auto_scale_min_capacity != null && value.virtual_router_auto_scale_min_capacity != 0 ? {
          virtualRouterAutoScaleConfiguration = {
            minCapacity = value.virtual_router_auto_scale_min_capacity
          }
        } : {},
      )
    }
  }
}
