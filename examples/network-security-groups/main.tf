provider "azapi" {}

# Required by the existing Virtual WAN module dependencies.
provider "azurerm" {
  features {}
}

data "azapi_client_config" "current" {}

resource "random_string" "suffix" {
  length  = 8
  lower   = true
  numeric = true
  special = false
  upper   = false
}

locals {
  suffix = random_string.suffix.result

  common_tags = {
    created_by  = "terraform"
    project     = "Azure Landing Zones"
    environment = "demo"
  }
}

resource "azapi_resource" "resource_group" {
  location               = var.location
  name                   = "rg-vwan-nsg-${local.suffix}"
  parent_id              = data.azapi_client_config.current.subscription_resource_id
  type                   = "Microsoft.Resources/resourceGroups@2024-03-01"
  body                   = {}
  response_export_values = []
  tags                   = local.common_tags
}

module "workload_nsg" {
  source  = "Azure/avm-res-network-networksecuritygroup/azurerm"
  version = "0.7.0"

  location         = var.location
  name             = "nsg-workload-${local.suffix}"
  parent_id        = azapi_resource.resource_group.id
  enable_telemetry = var.enable_telemetry
  security_rules = {
    allow_https = {
      name                       = "AllowHttpsInbound"
      access                     = "Allow"
      direction                  = "Inbound"
      priority                   = 100
      protocol                   = "Tcp"
      source_address_prefix      = "VirtualNetwork"
      source_port_range          = "*"
      destination_address_prefix = "*"
      destination_port_range     = "443"
    }
  }
  tags = local.common_tags
}

module "test" {
  source = "../../"

  enable_telemetry = var.enable_telemetry
  location         = var.location
  tags             = local.common_tags
  virtual_hubs = {
    primary = {
      location          = var.location
      default_parent_id = azapi_resource.resource_group.id

      enabled_resources = {
        firewall                              = false
        firewall_policy                       = false
        bastion                               = true
        virtual_network_gateway_express_route = false
        virtual_network_gateway_vpn           = false
        private_dns_zones                     = false
        private_dns_resolver                  = true
        sidecar_virtual_network               = true
      }

      hub = {
        name           = "vhub-nsg-${local.suffix}"
        address_prefix = "10.100.0.0/23"
      }

      network_security_groups = {
        dns = {
          name = "nsg-dns-${local.suffix}"

          security_rules = {
            allow_dns = {
              name                       = "AllowDnsInbound"
              access                     = "Allow"
              direction                  = "Inbound"
              priority                   = 100
              protocol                   = "*"
              source_address_prefix      = "VirtualNetwork"
              source_port_range          = "*"
              destination_address_prefix = "*"
              destination_port_range     = "53"
            }
          }
        }
      }

      bastion = {
        subnet_address_prefix                   = "10.101.250.0/26"
        network_security_group_creation_enabled = true
        network_security_group_name             = "nsg-bastion-${local.suffix}"
      }

      private_dns_resolver = {
        subnet_address_prefix = "10.101.251.0/28"
        network_security_group = {
          key = "dns"
        }
      }

      sidecar_virtual_network = {
        name          = "vnet-sidecar-${local.suffix}"
        address_space = ["10.101.0.0/16"]

        subnets = {
          workload = {
            name             = "snet-workload"
            address_prefixes = ["10.101.1.0/24"]

            network_security_group = {
              id = module.workload_nsg.resource_id
            }
          }
        }
      }
    }
  }
  virtual_wan_settings = {
    virtual_wan = {
      name                = "vwan-nsg-${local.suffix}"
      resource_group_name = azapi_resource.resource_group.name
    }
    enabled_resources = {
      ddos_protection_plan = false
    }
  }
}
