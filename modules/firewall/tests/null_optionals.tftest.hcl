mock_provider "azapi" {}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    insights_diagnostic_settings = "Microsoft.Insights/diagnosticSettings@2021-05-01-preview"
    network_azure_firewalls      = "Microsoft.Network/azureFirewalls@2025-07-01"
  }
}

run "all_optionals_null" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location             = "uksouth"
        resource_group_name  = "rg-test"
        sku_tier             = "Standard"
        name                 = "fw-null"
        sku_name             = null
        zones                = null
        firewall_policy_id   = null
        vhub_public_ip_count = null
        tags                 = null
      }
    }
    diagnostic_settings = {
      fw_a = {
        diag_a = {
          name                                     = null
          log_categories                           = null
          log_groups                               = null
          metric_categories                        = null
          log_analytics_destination_type           = null
          workspace_resource_id                    = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.OperationalInsights/workspaces/law-test"
          storage_account_resource_id              = null
          event_hub_authorization_rule_resource_id = null
          event_hub_name                           = null
          marketplace_partner_resource_id          = null
        }
      }
    }
  }

  assert {
    condition     = length(azapi_resource.fw["fw_a"].body.properties.ipConfigurations) == 0
    error_message = "ipConfigurations must be sent as a literal empty array, as AzureRM's always-non-nil expander did."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].body.properties.threatIntelMode == ""
    error_message = "threatIntelMode must be the empty string AzureRM sent unconditionally, not omitted."
  }

  assert {
    condition     = length(azapi_resource.fw["fw_a"].body.properties.additionalProperties) == 0
    error_message = "additionalProperties must be sent as a literal empty object, as AzureRM did."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].body.properties.sku.name == "AZFW_Hub"
    error_message = "sku.name must fall back to the variable default AZFW_Hub when sku_name is null."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].body.properties.sku.tier == "Standard"
    error_message = "sku.tier must carry the configured tier."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].body.properties.hubIPAddresses.publicIPs.count == 1
    error_message = "publicIPs.count must reproduce AzureRM's schema default of 1 when vhub_public_ip_count is null."
  }

  assert {
    condition     = tolist(azapi_resource.fw["fw_a"].body.zones) == tolist(["1", "2", "3"])
    error_message = "zones must fall back to the variable default [1,2,3], coerced to strings for ARM."
  }

  assert {
    condition     = length(azapi_resource.fw["fw_a"].tags) == 0
    error_message = "A null tags map must normalise to {} the way AzureRM's tags.Expand did."
  }

  assert {
    condition     = !can(azapi_resource.fw["fw_a"].body.properties.firewallPolicy)
    error_message = "firewallPolicy must be absent when firewall_policy_id is null, not an empty SubResource."
  }

  assert {
    condition     = !can(azapi_resource.fw["fw_a"].body.properties.hubIPAddresses.publicIPs.addresses)
    error_message = "publicIPs.addresses must be absent on create, matching the nil `existing` branch of expandFirewallVirtualHubSetting."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].parent_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
    error_message = "parent_id must be rebuilt from the hub ID's subscription plus the firewall's own resource group."
  }

  assert {
    condition     = azapi_update_resource.fw["fw_a"].body.properties.sku.tier == "Standard"
    error_message = "The merge writer must carry sku.tier, which AzureRM allowed to change in place (FW L81-89)."
  }

  assert {
    condition     = !can(azapi_update_resource.fw["fw_a"].body.properties.sku.name)
    error_message = "The merge writer must NOT carry sku.name; AzureRM marked sku_name ForceNew (FW L73)."
  }

  assert {
    condition     = !can(azapi_update_resource.fw["fw_a"].body.zones)
    error_message = "The merge writer must NOT carry zones; AzureRM marked them ForceNew (FW L227)."
  }

  assert {
    condition     = !can(azapi_update_resource.fw["fw_a"].body.properties.ipConfigurations)
    error_message = "The merge writer must not re-send create-only scaffolding such as ipConfigurations."
  }

  assert {
    condition     = !can(azapi_update_resource.fw["fw_a"].body.properties.hubIPAddresses.publicIPs.addresses)
    error_message = "The merge writer must omit publicIPs.addresses so the GET-then-merge preserves the live array."
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].name == "diag-fw-null"
    error_message = "A null diagnostic setting name must fall back to diag-<firewall name>."
  }

  assert {
    condition     = length(azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.logs) == 1
    error_message = "A null log_groups must fall back to [\"allLogs\"] and produce exactly one log entry."
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.logs[0].categoryGroup == "allLogs" && azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.logs[0].enabled == true
    error_message = "A log group entry must be {categoryGroup, enabled=true}, never a category."
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.metrics[0].category == "AllMetrics" && azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.metrics[0].enabled == true
    error_message = "A null metric_categories must fall back to [\"AllMetrics\"], enabled true."
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.logAnalyticsDestinationType == "Dedicated"
    error_message = "A null log_analytics_destination_type must fall back to the variable default Dedicated."
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.workspaceId == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.OperationalInsights/workspaces/law-test"
    error_message = "workspaceId must carry the configured workspace (DIAG L304-306)."
  }

  assert {
    condition     = !can(azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.eventHubAuthorizationRuleId)
    error_message = "eventHubAuthorizationRuleId must be absent when no authorization rule is set."
  }

  assert {
    condition     = !can(azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.eventHubName)
    error_message = "eventHubName must be absent when no authorization rule is set; AzureRM gates BOTH on the rule ID."
  }

  assert {
    condition     = !can(azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.storageAccountId)
    error_message = "storageAccountId must be absent when no storage account is set."
  }

  assert {
    condition     = !can(azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.marketplacePartnerId)
    error_message = "marketplacePartnerId must be absent when no partner resource is set."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].response_export_values != null && length(azapi_resource.fw["fw_a"].response_export_values) == 0
    error_message = "The full writer must declare response_export_values = [] -- present per TFFR4, and empty. A non-empty list here forces a full PUT of the stale state.body at adoption."
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].response_export_values != null && length(azapi_resource.diagnostic_setting["fw_a-diag_a"].response_export_values) == 0
    error_message = "The diagnostic setting writer must declare response_export_values = [] too."
  }

  assert {
    condition     = tolist(data.azapi_resource.fw_hub_ip_addresses["fw_a"].response_export_values) == tolist(["properties.hubIPAddresses"])
    error_message = "The hub IP data source must export only properties.hubIPAddresses -- never [\"*\"], which would pull the whole firewall body into state."
  }

  assert {
    condition     = output.resource_object["fw_a"].virtual_hub[0].virtual_hub_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
    error_message = "resource_object.virtual_hub must keep AzureRM's one-element shape; modules/virtual-wan indexes it positionally."
  }

  assert {
    condition = tolist(output.full_writer_ignored_attributes) == tolist([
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
    ])
    error_message = "The full writer's silence contract must be exactly the 17 audited attributes. If azapi added an 18th, audit it before changing this list."
  }
}

run "all_optionals_set" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location             = "uksouth"
        resource_group_name  = "rg-test"
        sku_name             = "AZFW_Hub"
        sku_tier             = "Premium"
        name                 = "fw-full"
        zones                = [3, 1, 1]
        firewall_policy_id   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/firewallPolicies/afwp-test"
        vhub_public_ip_count = "3"
        tags                 = { env = "test" }
      }
    }
    diagnostic_settings = {
      fw_a = {
        diag_a = {
          name                                     = "diag-custom"
          log_categories                           = ["AzureFirewallApplicationRule", "AzureFirewallNetworkRule"]
          log_groups                               = ["allLogs"]
          metric_categories                        = ["AllMetrics"]
          log_analytics_destination_type           = "AzureDiagnostics"
          workspace_resource_id                    = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.OperationalInsights/workspaces/law-test"
          storage_account_resource_id              = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Storage/storageAccounts/sttest"
          event_hub_authorization_rule_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.EventHub/namespaces/ehn-test/authorizationRules/RootManageSharedAccessKey"
          event_hub_name                           = "eh-test"
          marketplace_partner_resource_id          = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Datadog/monitors/dd-test"
        }
      }
    }
  }

  assert {
    condition     = tolist(azapi_resource.fw["fw_a"].body.zones) == tolist(["1", "3"])
    error_message = "zones must be de-duplicated and stringified, reproducing AzureRM's TypeSet of TypeString."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].body.properties.hubIPAddresses.publicIPs.count == 3
    error_message = "vhub_public_ip_count must reach ARM as a JSON number, reproducing AzureRM's TypeInt coercion."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].body.properties.firewallPolicy.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/firewallPolicies/afwp-test"
    error_message = "firewallPolicy must be a SubResource wrapping the configured policy ID (FW L315-317)."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].body.properties.sku.name == "AZFW_Hub" && azapi_resource.fw["fw_a"].body.properties.sku.tier == "Premium"
    error_message = "Both sku members must be present when both inputs are non-empty (FW L325-337)."
  }

  assert {
    condition     = azapi_resource.fw["fw_a"].tags["env"] == "test"
    error_message = "Configured tags must reach the firewall."
  }

  assert {
    condition     = azapi_update_resource.fw["fw_a"].body.properties.firewallPolicy.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/firewallPolicies/afwp-test"
    error_message = "The merge writer must carry firewallPolicy; AzureRM allowed it to change in place (FW L91-95)."
  }

  assert {
    condition     = azapi_update_resource.fw["fw_a"].body.properties.hubIPAddresses.publicIPs.count == 3
    error_message = "The merge writer must carry the public IP count; AzureRM allowed it to change in place (FW L208-213)."
  }

  assert {
    condition     = !can(azapi_update_resource.fw["fw_a"].body.tags)
    error_message = "The merge writer must NOT carry a tags key: a merge writer can never remove a tag (REG-1). Tags belong on azapi_resource_action.tags."
  }

  assert {
    condition     = azapi_resource_action.tags["fw_a"].body.properties.tags["env"] == "test"
    error_message = "The tag writer owns tags on day 2 and must carry them."
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].name == "diag-custom"
    error_message = "An explicit diagnostic setting name must win over the generated one."
  }

  assert {
    condition     = length(azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.logs) == 3
    error_message = "log_categories and log_groups must both contribute entries to the single ARM logs array."
  }

  assert {
    condition     = !can(azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.logs[0].categoryGroup)
    error_message = "A log CATEGORY entry must not also carry a categoryGroup key; AzureRM's switch sets exactly one (DIAG L653-660)."
  }

  assert {
    condition     = !can(azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.logs[2].category)
    error_message = "A log GROUP entry must not also carry a category key; AzureRM's switch sets exactly one (DIAG L653-660)."
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.eventHubAuthorizationRuleId != null && azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.eventHubName == "eh-test"
    error_message = "Both event hub members must be emitted together (DIAG L298-301)."
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.storageAccountId != null && azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.marketplacePartnerId != null
    error_message = "storageAccountId and marketplacePartnerId must be emitted when configured."
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.logAnalyticsDestinationType == "AzureDiagnostics"
    error_message = "The configured log_analytics_destination_type must win over the default."
  }
}

run "zones_empty_omits_the_key" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Basic"
        name                = "fw-nozones"
        zones               = []
      }
    }
    diagnostic_settings = {}
  }

  assert {
    condition     = !can(azapi_resource.fw["fw_a"].body.zones)
    error_message = "An empty zones list must omit the zones key entirely, not send []."
  }

  assert {
    condition     = length(azapi_resource.diagnostic_setting) == 0
    error_message = "An empty diagnostic_settings map must create no diagnostic settings."
  }
}

run "event_hub_name_null_still_emits_empty_string" {
  command = plan

  variables {
    firewalls = {
      fw_a = {
        virtual_hub_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualHubs/vhub-test"
        location            = "uksouth"
        resource_group_name = "rg-test"
        sku_tier            = "Standard"
        name                = "fw-eh"
      }
    }
    diagnostic_settings = {
      fw_a = {
        diag_a = {
          event_hub_authorization_rule_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.EventHub/namespaces/ehn-test/authorizationRules/RootManageSharedAccessKey"
          event_hub_name                           = null
        }
      }
    }
  }

  assert {
    condition     = azapi_resource.diagnostic_setting["fw_a-diag_a"].body.properties.eventHubName == ""
    error_message = "A null event_hub_name alongside an authorization rule must send an empty string, not omit the key (DIAG L298-301)."
  }
}

run "empty_map" {
  command = plan

  variables {
    firewalls           = {}
    diagnostic_settings = {}
  }

  assert {
    condition     = length(azapi_resource.fw) == 0
    error_message = "An empty firewalls map must create no firewalls."
  }

  assert {
    condition     = length(azapi_update_resource.fw) == 0
    error_message = "An empty firewalls map must create no merge writers."
  }

  assert {
    condition     = length(azapi_resource.diagnostic_setting) == 0
    error_message = "An empty diagnostic_settings map must create no diagnostic settings."
  }

  assert {
    condition     = length(output.resource) == 0 && length(output.resource_id) == 0 && length(output.diagnostic_settings_resource_ids) == 0
    error_message = "The outputs must degrade to empty collections rather than erroring on an empty input map."
  }
}
