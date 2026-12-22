mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-tags"
    }
  }

  mock_data "azapi_client_config" {
    defaults = {
      subscription_id = "00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  enable_telemetry = false
  location         = "eastus"
  resource_types = {
    network_virtual_hubs = "Microsoft.Network/virtualHubs@2025-07-01"
  }
}

run "tag_writer_exists_per_hub" {
  command = plan

  variables {
    virtual_hubs = {
      hub_a = {
        name                = "vhub-tags-a"
        location            = "uksouth"
        resource_group_name = "rg-test"
        address_prefix      = "10.0.0.0/23"
        virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        tags                = { env = "test", owner = "alz" }
      }
      hub_b = {
        name                = "vhub-tags-b"
        location            = "uksouth"
        resource_group_name = "rg-test"
        address_prefix      = "10.0.2.0/23"
        virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        tags                = null
      }
    }
  }

  assert {
    condition     = sort(keys(azapi_resource_action.tags)) == sort(keys(azapi_resource.this))
    error_message = "there must be exactly one tag writer per hub, keyed identically to the full writer."
  }

  assert {
    condition     = tomap(azapi_resource_action.tags["hub_a"].body.properties.tags) == tomap({ env = "test", owner = "alz" })
    error_message = "the tag writer must carry the configured tag map verbatim."
  }

  assert {
    condition     = azapi_resource_action.tags["hub_b"].body.properties.tags != null && length(azapi_resource_action.tags["hub_b"].body.properties.tags) == 0
    error_message = "a hub with null tags must still PUT an empty map, never a null and never an omitted key."
  }

  assert {
    condition     = azapi_resource_action.tags["hub_a"].method == "PUT" && azapi_resource_action.tags["hub_a"].type == "Microsoft.Resources/tags@2021-04-01"
    error_message = "the tag writer must be a PUT against Microsoft.Resources/tags@2021-04-01: that is what replaces the whole tag set instead of merging into it."
  }

  assert {
    condition     = !can(azapi_update_resource.this["hub_a"].body.tags) && !can(azapi_update_resource.this["hub_b"].body.tags)
    error_message = "the merge writer must NOT carry a tags key in its body: a merge writer can never remove a tag (REG-1)."
  }
}

run "no_hubs_no_tag_writers" {
  command = plan

  variables {
    virtual_hubs = {}
  }

  assert {
    condition     = length(azapi_resource_action.tags) == 0
    error_message = "with no hubs configured there must be no tag writers: the action's for_each is the hub map itself."
  }
}

run "tag_writer_targets_the_full_writers_id" {
  command = apply

  variables {
    virtual_hubs = {
      hub_a = {
        name                = "vhub-tags-a"
        location            = "uksouth"
        resource_group_name = "rg-test"
        address_prefix      = "10.0.0.0/23"
        virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        tags                = { env = "test" }
      }
    }
  }

  assert {
    condition     = azapi_resource_action.tags["hub_a"].resource_id == "${azapi_resource.this["hub_a"].id}/providers/Microsoft.Resources/tags/default"
    error_message = "the tag writer must target the FULL writer's ARM id plus /providers/Microsoft.Resources/tags/default."
  }
}

run "tags_depends_on_does_not_change_the_body" {
  command = plan

  variables {
    tags_depends_on = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/firewallPolicies/fwp-test"]
    virtual_hubs = {
      hub_a = {
        name                = "vhub-tags-a"
        location            = "uksouth"
        resource_group_name = "rg-test"
        address_prefix      = "10.0.0.0/23"
        virtual_wan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualWans/vwan-test"
        tags                = { env = "test" }
      }
    }
  }

  assert {
    condition     = tomap(azapi_resource_action.tags["hub_a"].body.properties.tags) == tomap({ env = "test" }) && azapi_resource_action.tags["hub_a"].method == "PUT"
    error_message = "tags_depends_on must not change the tag writer's body or method."
  }
}
