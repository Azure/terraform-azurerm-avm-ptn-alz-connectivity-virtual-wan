terraform {
  required_version = ">= 1.12, < 2.0"

  required_providers {
    # This example declares no azapi_* address of its own; azapi arrives through the
    # module under test. The pin is kept so the example resolves the same provider
    # version the module does. The annotation must be the line IMMEDIATELY above.
    # tflint-ignore: terraform_unused_required_providers
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.12"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }
}

resource "random_string" "suffix" {
  length  = 4
  numeric = true
  special = false
  upper   = false
}

locals {
  common_tags = {
    created_by  = "terraform"
    project     = "Azure Landing Zones"
    owner       = "avm"
    environment = "demo"
  }
  resource_groups = {
    hub_primary = {
      name     = "rg-hub-primary-${random_string.suffix.result}"
      location = "eastus"
    }
    hub_secondary = {
      name     = "rg-hub-secondary-${random_string.suffix.result}"
      location = "eastus2"
    }
  }
}

module "resource_groups" {
  source   = "Azure/avm-res-resources-resourcegroup/azurerm"
  version  = "0.5.0"
  for_each = local.resource_groups

  location         = each.value.location
  name             = each.value.name
  enable_telemetry = var.enable_telemetry
  tags             = local.common_tags
}

module "resource_group_vnet_demo_01" {
  source  = "Azure/avm-res-resources-resourcegroup/azurerm"
  version = "0.5.0"

  location         = local.resource_groups["hub_primary"].location
  name             = "rg-vnet-demo-01-${random_string.suffix.result}"
  enable_telemetry = var.enable_telemetry
  tags             = local.common_tags
}

module "virtual_network" {
  source  = "Azure/avm-res-network-virtualnetwork/azurerm"
  version = "0.23.0"

  location         = local.resource_groups["hub_primary"].location
  parent_id        = module.resource_group_vnet_demo_01.resource_id
  address_space    = ["10.100.0.0/16"]
  enable_telemetry = var.enable_telemetry
  name             = "vnet-demo-01"
  tags             = local.common_tags
}

# This is the module call
module "test" {
  source = "../../"

  enable_telemetry = var.enable_telemetry
  location         = var.location
  tags             = local.common_tags
  virtual_hubs = {
    primary = {
      enabled_resources = {
        sidecar_virtual_network               = true
        bastion                               = false
        firewall                              = false
        private_dns_resolver                  = false
        virtual_network_gateway_express_route = false
        virtual_network_gateway_vpn           = false
        private_dns_zones                     = false
      }
      location = local.resource_groups["hub_primary"].location
      # default_hub_address_space = "10.0.0.0/16"
      default_parent_id = module.resource_groups["hub_primary"].resource_id
      virtual_network_connections = {
        vnet_demo_01 = {
          name                      = "vnet-connection-demo-01"
          remote_virtual_network_id = module.virtual_network.resource_id
          internet_security_enabled = true
        }
      }
      route_tables = {
        # Route table that references a sibling virtual network connection by key. The module
        # resolves `vnet_connection_key` to the connection's resource ID, so consumers never
        # have to know the generated ID or hand-build it.
        demo_01 = {
          name   = "rt-demo-01"
          labels = ["demo"]
          routes = {
            to_vnet_demo_01 = {
              name                = "to-vnet-demo-01"
              destinations        = ["10.100.0.0/16"]
              destinations_type   = "CIDR"
              vnet_connection_key = "vnet_demo_01"
            }
          }
        }
        # Route table declared without any routes. Labels-only route tables are valid in
        # Azure, so `routes` must be safely omittable.
        labels_only = {
          name   = "rt-labels-only"
          labels = ["demo-labels-only"]
        }
      }
    }
    secondary = {
      enabled_resources = {
        sidecar_virtual_network               = true
        bastion                               = false
        firewall                              = false
        private_dns_resolver                  = false
        virtual_network_gateway_express_route = false
        virtual_network_gateway_vpn           = false
        private_dns_zones                     = false
      }
      location = local.resource_groups["hub_secondary"].location
      # default_hub_address_space = "10.1.0.0/16"
      default_parent_id = module.resource_groups["hub_secondary"].resource_id
    }
  }
  virtual_wan_settings = {
    enabled_resources = {
      ddos_protection_plan = false
    }
  }
}
