variable "tag_value" {
  type = string
}

data "azapi_client_config" "current" {}

data "azapi_resource" "subscription" {
  resource_id            = data.azapi_client_config.current.subscription_resource_id
  response_export_values = ["displayName"]
  type                   = "Microsoft.Resources/subscriptions@2022-12-01"
}

resource "random_id" "suffix" {
  byte_length = 4
}

resource "azapi_resource" "resource_group" {
  location  = "eastus2"
  name      = "rg-vwan-probe-${random_id.suffix.hex}"
  parent_id = data.azapi_client_config.current.subscription_resource_id
  type      = "Microsoft.Resources/resourceGroups@2024-03-01"

  lifecycle {
    precondition {
      condition = (
        data.azapi_client_config.current.tenant_id == "84f851fb-fdde-4254-b2a1-3b08f13a61be" &&
        can(regex("^sub-avm-test-[0-9]{3}$", data.azapi_resource.subscription.output.displayName))
      )
      error_message = "The sidecar probe is restricted to sub-avm-test subscriptions in the BAMI tenant."
    }
  }
}

module "sidecar" {
  source  = "Azure/avm-res-network-virtualnetwork/azurerm"
  version = "0.23.0"

  address_space    = ["10.121.0.0/16"]
  enable_telemetry = false
  location         = azapi_resource.resource_group.location
  name             = "sidecar"
  parent_id        = azapi_resource.resource_group.id
  tags             = { probe = var.tag_value }
}

resource "azapi_resource" "virtual_wan" {
  location  = azapi_resource.resource_group.location
  name      = "probe-wan"
  parent_id = azapi_resource.resource_group.id
  type      = "Microsoft.Network/virtualWans@2024-07-01"
  body = {
    properties = {
      type = "Standard"
    }
  }
}

resource "azapi_resource" "virtual_hub" {
  location  = azapi_resource.resource_group.location
  name      = "probe-hub"
  parent_id = azapi_resource.resource_group.id
  type      = "Microsoft.Network/virtualHubs@2024-07-01"
  body = {
    properties = {
      addressPrefix = "10.122.0.0/23"
      sku           = "Standard"
      virtualWan    = { id = azapi_resource.virtual_wan.id }
    }
  }
}

resource "azapi_resource" "subnet" {
  name      = "workload"
  parent_id = module.sidecar.resource_id
  type      = "Microsoft.Network/virtualNetworks/subnets@2024-07-01"
  body = {
    properties = { addressPrefix = "10.121.1.0/24" }
  }
}

resource "azapi_resource" "hub_connection" {
  name      = "probe-connection"
  parent_id = azapi_resource.virtual_hub.id
  type      = "Microsoft.Network/virtualHubs/hubVirtualNetworkConnections@2024-07-01"
  body = {
    properties = {
      enableInternetSecurity = false
      remoteVirtualNetwork   = { id = module.sidecar.resource_id }
    }
  }
  depends_on = [azapi_resource.subnet]
}

data "azapi_resource" "sidecar" {
  resource_id            = module.sidecar.resource_id
  response_export_values = ["properties.subnets", "properties.virtualNetworkPeerings", "tags"]
  type                   = "Microsoft.Network/virtualNetworks@2024-07-01"

  depends_on = [azapi_resource.hub_connection, module.sidecar]
}

output "subnet_names" {
  value = [for subnet in data.azapi_resource.sidecar.output.properties.subnets : subnet.name]
}

output "peering_names" {
  value = [for peering in data.azapi_resource.sidecar.output.properties.virtualNetworkPeerings : peering.name]
}

output "resource_group_id" {
  value = azapi_resource.resource_group.id
}

output "location" {
  value = azapi_resource.resource_group.location
}

output "vnet_id" {
  value = module.sidecar.resource_id
}
