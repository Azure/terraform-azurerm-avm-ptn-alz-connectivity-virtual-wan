run "create_sidecar_and_hub_connection" {
  command   = apply
  state_key = "seed"

  module {
    source = "./tests/integration/fixtures/sidecar-parent-update"
  }

  variables {
    tag_value = "initial"
  }

  assert {
    condition = (
      contains(output.subnet_names, "workload") &&
      length([for name in output.peering_names : name if startswith(lower(name), "remotevnettohubpeering")]) == 1
    )
    error_message = "Azure must report the subnet and a vWAN-managed RemoteVnetToHubPeering before import."
  }
}

run "preview_imported_parent_update" {
  command   = plan
  state_key = "adopt"

  module {
    source = "./tests/integration/fixtures/sidecar-parent-adopt"
  }

  variables {
    existing_vnet_id = run.create_sidecar_and_hub_connection.vnet_id
    location         = run.create_sidecar_and_hub_connection.location
    parent_id        = run.create_sidecar_and_hub_connection.resource_group_id
  }

  assert {
    condition     = module.sidecar.resource.tags.probe == "updated"
    error_message = "The imported parent plan must update the probe tag."
  }
}

run "apply_imported_parent_update" {
  command   = apply
  state_key = "adopt"

  module {
    source = "./tests/integration/fixtures/sidecar-parent-adopt"
  }

  variables {
    existing_vnet_id = run.create_sidecar_and_hub_connection.vnet_id
    location         = run.create_sidecar_and_hub_connection.location
    parent_id        = run.create_sidecar_and_hub_connection.resource_group_id
  }

  assert {
    condition     = output.tag_value == "updated"
    error_message = "Azure must report the updated tag after importing the parent VNet."
  }

  assert {
    condition = (
      contains(output.subnet_names, "workload") &&
      contains(output.peering_names, one([for name in run.create_sidecar_and_hub_connection.peering_names : name if startswith(lower(name), "remotevnettohubpeering")]))
    )
    error_message = "Updating the imported parent must preserve its subnet and the same vWAN-managed peering in Azure."
  }
}

run "detach_imported_parent" {
  command   = apply
  state_key = "adopt"

  module {
    source = "./tests/integration/fixtures/sidecar-parent-detach"
  }
}
