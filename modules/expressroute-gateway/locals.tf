locals {
  expressroute_gateways = var.expressroute_gateways != null ? var.expressroute_gateways : {}

  expressroute_gateway_parent_ids = {
    for key, value in local.expressroute_gateways :
    key => format("/subscriptions/%s/resourceGroups/%s", split("/", value.virtual_hub_id)[2], value.resource_group_name)
  }

  expressroute_gateway_bodies = {
    for key, value in local.expressroute_gateways : key => {
      properties = {
        allowNonVirtualWanTraffic = try(value.allow_non_virtual_wan_traffic, null) != null ? value.allow_non_virtual_wan_traffic : false

        autoScaleConfiguration = {
          bounds = {
            min = try(value.scale_units, null) != null ? value.scale_units : 1
          }
        }

        virtualHub = { id = value.virtual_hub_id }
      }
    }
  }

  # tflint-ignore: terraform_unused_declarations // documents the ignore_changes list below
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
