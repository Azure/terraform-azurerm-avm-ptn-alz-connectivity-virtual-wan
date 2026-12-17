variable "existing_vnet_id" {
  type = string
}

variable "location" {
  type = string
}

variable "parent_id" {
  type = string
}

data "azapi_client_config" "current" {}

data "azapi_resource" "subscription" {
  resource_id            = data.azapi_client_config.current.subscription_resource_id
  response_export_values = ["displayName"]
  type                   = "Microsoft.Resources/subscriptions@2022-12-01"
}

resource "terraform_data" "scope_guard" {
  lifecycle {
    precondition {
      condition = (
        data.azapi_client_config.current.tenant_id == "84f851fb-fdde-4254-b2a1-3b08f13a61be" &&
        can(regex("^sub-avm-test-[0-9]{3}$", data.azapi_resource.subscription.output.displayName)) &&
        startswith(lower(var.parent_id), lower("${data.azapi_client_config.current.subscription_resource_id}/resourceGroups/")) &&
        startswith(lower(var.existing_vnet_id), lower("${var.parent_id}/providers/Microsoft.Network/virtualNetworks/"))
      )
      error_message = "The sidecar probe is restricted to sub-avm-test subscriptions in the BAMI tenant."
    }
  }
}

import {
  to = module.sidecar.azapi_resource.vnet
  id = var.existing_vnet_id
}

module "sidecar" {
  source  = "Azure/avm-res-network-virtualnetwork/azurerm"
  version = "0.23.0"

  address_space    = ["10.121.0.0/16"]
  enable_telemetry = false
  location         = var.location
  name             = element(reverse(split("/", var.existing_vnet_id)), 0)
  parent_id        = var.parent_id
  tags             = { probe = "updated" }

  depends_on = [terraform_data.scope_guard]
}

data "azapi_resource" "sidecar" {
  resource_id            = var.existing_vnet_id
  response_export_values = ["properties.subnets", "properties.virtualNetworkPeerings", "tags"]
  type                   = "Microsoft.Network/virtualNetworks@2024-07-01"

  depends_on = [module.sidecar]
}

output "subnet_names" {
  value = [for subnet in data.azapi_resource.sidecar.output.properties.subnets : subnet.name]
}

output "peering_names" {
  value = [for peering in data.azapi_resource.sidecar.output.properties.virtualNetworkPeerings : peering.name]
}

output "tag_value" {
  value = data.azapi_resource.sidecar.output.tags.probe
}
