mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-tffr4"
    }
  }
  mock_data "azapi_client_config" {
    defaults = {
      subscription_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
    }
  }
}

run "seed_state_with_an_empty_export_list" {
  command   = apply
  state_key = "tffr4"

  module {
    source = "./tests/unit/fixtures/tffr4_ignore_changes"
  }

  variables {
    export_values = []
  }

  assert {
    condition = (
      azapi_resource.guarded.response_export_values != null && length(azapi_resource.guarded.response_export_values) == 0 &&
      azapi_resource.unguarded.response_export_values != null && length(azapi_resource.unguarded.response_export_values) == 0
    )
    error_message = "Both fixture resources must start from a declared, empty response_export_values -- the state this repository's modules produce."
  }
}

run "ignore_changes_pins_the_prior_export_list" {
  command   = plan
  state_key = "tffr4"

  module {
    source = "./tests/unit/fixtures/tffr4_ignore_changes"
  }

  variables {
    export_values = ["properties.provisioningState"]
  }

  assert {
    condition     = azapi_resource.guarded.response_export_values != null && length(azapi_resource.guarded.response_export_values) == 0
    error_message = "lifecycle.ignore_changes must contain response_export_values: the planned value has to stay at the prior state value, not follow the configuration. Without this, an adoption's null-vs-[] difference alone forces a full PUT of the stale state.body."
  }

  assert {
    condition     = join("|", azapi_resource.unguarded.response_export_values) == "properties.provisioningState"
    error_message = "The control resource must follow its configuration. If it does not, this test is no longer discriminating and the assertion above proves nothing."
  }
}

run "editing_the_export_list_alone_does_not_take_effect" {
  command   = apply
  state_key = "tffr4"

  module {
    source = "./tests/unit/fixtures/tffr4_ignore_changes"
  }

  variables {
    export_values = ["properties.provisioningState"]
  }

  assert {
    condition     = azapi_resource.guarded.response_export_values != null && length(azapi_resource.guarded.response_export_values) == 0
    error_message = "Applying a changed export list must NOT update a resource that ignores the attribute. If this ever passes through, the 'a future export-list change needs its own migration' warning in docs/upgrade-guide.md and in every writer comment is wrong and must be rewritten."
  }
}

run "route_map_declares_an_empty_export_list" {
  command   = apply
  state_key = "tffr4_route_map"

  module {
    source = "./modules/route-map"
  }

  variables {
    enable_telemetry = false
    name             = "rm-tffr4"
    virtual_hub_id   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualHubs/vhub-test"
  }

  assert {
    condition     = azapi_resource.route_map.response_export_values != null && length(azapi_resource.route_map.response_export_values) == 0
    error_message = "modules/route-map must declare response_export_values -- TFFR4 is Severity-MUST -- and must declare it EMPTY, because nothing in outputs.tf reads .output and the computed-output rule keeps a computed .output out of a module output."
  }
}
