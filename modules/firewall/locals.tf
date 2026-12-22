locals {
  timeouts = {
    network_azure_firewalls = {
      create = var.timeouts.create != null ? var.timeouts.create : "90m"
      read   = var.timeouts.read != null ? var.timeouts.read : "5m"
      update = var.timeouts.update != null ? var.timeouts.update : "90m"
      delete = var.timeouts.delete != null ? var.timeouts.delete : "90m"
    }
    insights_diagnostic_settings = {
      create = var.timeouts.create != null ? var.timeouts.create : "30m"
      read   = var.timeouts.read != null ? var.timeouts.read : "5m"
      update = var.timeouts.update != null ? var.timeouts.update : "30m"
      delete = var.timeouts.delete != null ? var.timeouts.delete : "60m"
    }
  }
}

locals {
  flattened_diagnostic_settings = {
    for v in
    flatten([
      for hub_key, diag_map in var.diagnostic_settings : [
        for setting_key, setting_val in diag_map : {
          value                  = setting_val
          virtual_hub_key        = hub_key
          diagnostic_setting_key = setting_key
        }
      ]
      ]) : "${v.virtual_hub_key}-${v.diagnostic_setting_key}" => {
      data                   = v.value
      virtual_hub_key        = v.virtual_hub_key
      diagnostic_setting_key = v.diagnostic_setting_key
    }
  }

  all_firewalls = var.firewalls != null ? var.firewalls : {}

  customer_mode = { for key, firewall in local.all_firewalls : key => length(firewall.ip_configurations) > 0 }
  firewalls     = { for key, firewall in local.all_firewalls : key => firewall if !local.customer_mode[key] }

  firewall_parent_ids = {
    for key, value in local.firewalls :
    key => format("/subscriptions/%s/resourceGroups/%s", split("/", value.virtual_hub_id)[2], value.resource_group_name)
  }

  firewall_zones = {
    for key, value in local.firewalls :
    key => tolist(toset([for zone in(value.zones != null ? value.zones : []) : tostring(zone)]))
  }

  firewall_public_ip_counts = {
    for key, value in local.firewalls :
    key => value.vhub_public_ip_count != null ? tonumber(value.vhub_public_ip_count) : 1
  }

  firewall_skus = {
    for key, value in local.firewalls : key => merge(
      value.sku_name != null && value.sku_name != "" ? { name = value.sku_name } : {},
      value.sku_tier != null && value.sku_tier != "" ? { tier = value.sku_tier } : {},
    )
  }

  firewall_bodies = {
    for key, value in local.firewalls : key => merge(
      length(local.firewall_zones[key]) > 0 ? { zones = local.firewall_zones[key] } : {},
      {
        properties = merge(
          {
            ipConfigurations = []

            threatIntelMode = ""

            additionalProperties = {}

            virtualHub = { id = value.virtual_hub_id }

            hubIPAddresses = {
              publicIPs = {
                count = local.firewall_public_ip_counts[key]
              }
            }
          },
          value.firewall_policy_id != null && value.firewall_policy_id != "" ? {
            firewallPolicy = { id = value.firewall_policy_id }
          } : {},
          length(local.firewall_skus[key]) > 0 ? { sku = local.firewall_skus[key] } : {},
        )
      },
    )
  }

  firewall_tags = {
    for key, value in local.firewalls : key => value.tags != null ? value.tags : {}
  }

  firewall_update_bodies = {
    for key, value in local.firewalls : key => {
      properties = merge(
        {
          virtualHub = { id = value.virtual_hub_id }
          hubIPAddresses = {
            publicIPs = {
              count = local.firewall_public_ip_counts[key]
            }
          }
        },
        value.sku_tier != null && value.sku_tier != "" ? { sku = { tier = value.sku_tier } } : {},
        value.firewall_policy_id != null && value.firewall_policy_id != "" ? {
          firewallPolicy = { id = value.firewall_policy_id }
        } : {},
      )
    }
  }

  firewall_state_sku_names = {
    for key, _ in local.firewalls :
    key => try(lower(tostring(azapi_resource.fw[key].body.properties.sku.name)), null)
  }
  firewall_config_sku_names = {
    for key, _ in local.firewalls :
    key => try(lower(tostring(local.firewall_bodies[key].properties.sku.name)), null)
  }

  firewall_state_zones = {
    for key, _ in local.firewalls :
    key => toset(try([for zone in azapi_resource.fw[key].body.zones : tostring(zone)], []))
  }
  firewall_config_zones = {
    for key, _ in local.firewalls :
    key => toset(try([for zone in local.firewall_bodies[key].zones : tostring(zone)], []))
  }

  firewall_private_ip_addresses = {
    for key, _ in local.firewalls :
    key => try(tostring(data.azapi_resource.fw_hub_ip_addresses[key].output.properties.hubIPAddresses.privateIPAddress), null)
  }

  firewall_public_ip_addresses = {
    for key, _ in local.firewalls :
    key => try(tolist([
      for entry in data.azapi_resource.fw_hub_ip_addresses[key].output.properties.hubIPAddresses.publicIPs.addresses :
      tostring(entry.address)
    ]), tolist([]))
  }

  diagnostic_setting_bodies = {
    for key, value in local.flattened_diagnostic_settings : key => {
      properties = merge(
        {
          logs = concat(
            [for category in(value.data.log_categories != null ? value.data.log_categories : []) : {
              category = category
              enabled  = true
            }],
            [for group in(value.data.log_groups != null ? value.data.log_groups : []) : {
              categoryGroup = group
              enabled       = true
            }],
          )

          metrics = [for category in(value.data.metric_categories != null ? value.data.metric_categories : []) : {
            category = category
            enabled  = true
          }]
        },
        value.data.event_hub_authorization_rule_resource_id != null && value.data.event_hub_authorization_rule_resource_id != "" ? {
          eventHubAuthorizationRuleId = value.data.event_hub_authorization_rule_resource_id
          eventHubName                = value.data.event_hub_name != null ? value.data.event_hub_name : ""
        } : {},
        value.data.workspace_resource_id != null && value.data.workspace_resource_id != "" ? {
          workspaceId = value.data.workspace_resource_id
        } : {},
        value.data.storage_account_resource_id != null && value.data.storage_account_resource_id != "" ? {
          storageAccountId = value.data.storage_account_resource_id
        } : {},
        value.data.marketplace_partner_resource_id != null && value.data.marketplace_partner_resource_id != "" ? {
          marketplacePartnerId = value.data.marketplace_partner_resource_id
        } : {},
        value.data.log_analytics_destination_type != null && value.data.log_analytics_destination_type != "" ? {
          logAnalyticsDestinationType = value.data.log_analytics_destination_type
        } : {},
      )
    }
  }

  full_writer_ignored_attributes = [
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
}

locals {
  # Unknown discovery deliberately makes customer cardinality unplannable, before a legacy instance can be destroyed.
  customer_firewalls = {
    for key, firewall in local.requested_customer_firewalls : key => firewall
    if contains(["absent", "managed", "customer"], local.existing_public_ip_modes[key])
  }
  diagnostic_settings_v2 = {
    for key, setting in local.flattened_diagnostic_settings : key => {
      name = coalesce(setting.data.name, "diag-${local.all_firewalls[setting.virtual_hub_key].name}")
      logs = concat(
        [for category in coalesce(setting.data.log_categories, []) : { category = category, category_group = null }],
        [for group in coalesce(setting.data.log_groups, []) : { category = null, category_group = group }]
      )
      metrics                                  = [for category in coalesce(setting.data.metric_categories, []) : { category = category }]
      log_analytics_destination_type           = setting.data.log_analytics_destination_type
      workspace_resource_id                    = setting.data.workspace_resource_id
      storage_account_resource_id              = setting.data.storage_account_resource_id
      event_hub_authorization_rule_resource_id = setting.data.event_hub_authorization_rule_resource_id
      event_hub_name                           = setting.data.event_hub_name
      marketplace_partner_resource_id          = setting.data.marketplace_partner_resource_id
    }
  }
  existing_customer_mode = {
    for key, firewall in local.existing_firewalls : key => length(try([
      for configuration in firewall.properties.ipConfigurations : configuration
      if try(configuration.properties.publicIPAddress.id, null) != null
    ], [])) > 0
  }
  existing_firewalls = {
    for key, firewall in local.requested_customer_firewalls : key => one([
      for existing in local.existing_firewalls_by_name[key] : existing
      if lower(provider::azapi::parse_resource_id("Microsoft.Network/azureFirewalls", existing.id).resource_group_name) == lower(firewall.resource_group_name)
    ])
  }
  existing_firewalls_by_name = {
    for key, firewall in local.requested_customer_firewalls : key => [
      for existing in one(data.azapi_resource_list.firewalls).output.firewalls : existing
      if lower(existing.name) == lower(firewall.name)
    ]
  }
  existing_public_ip_modes = {
    for key, firewall in local.existing_firewalls : key =>
    firewall == null ? "absent" : local.existing_customer_mode[key] ? "customer" : "managed"
  }
  firewall_summaries = merge(
    { for key, firewall in azapi_resource.fw : key => { id = firewall.id, name = firewall.name } },
    { for key, firewall in module.customer_firewalls : key => { id = firewall.resource_id, name = firewall.name } }
  )
  parent_ids = {
    for key, firewall in local.requested_customer_firewalls : key =>
    "/subscriptions/${one(data.azapi_client_config.current).subscription_id}/resourceGroups/${firewall.resource_group_name}"
  }
  requested_customer_firewalls = { for key, firewall in local.all_firewalls : key => firewall if local.customer_mode[key] }
}
