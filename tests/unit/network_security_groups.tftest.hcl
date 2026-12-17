# Regression tests for Azure/Azure-Landing-Zones#380.
# Verify invalid NSG selectors are rejected before deployment.

mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-sidecar-test"
    }
  }
  mock_data "azapi_client_config" {
    defaults = {
      subscription_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
    }
  }
}

mock_provider "azurerm" {
  mock_data "azurerm_public_ip" {
    defaults = {
      id    = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/pip-bastion"
      zones = ["1", "2", "3"]
    }
  }
}

mock_provider "random" {}

override_module {
  target = module.regions

  outputs = {
    regions_by_name = {
      eastus = {
        zones = ["1", "2", "3"]
      }
      westus2 = {
        zones = ["1", "2", "3"]
      }
    }
  }
}

override_module {
  target = module.virtual_wan
}

variables {
  enable_telemetry = false

  virtual_wan_settings = {
    enabled_resources = {
      ddos_protection_plan = false
    }
  }
}

run "subnet_nsg_id_and_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          workload = {
            name = "nsg-workload"
          }
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]
              network_security_group = {
                id  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
                key = "workload"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "subnet_nsg_without_id_or_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
          subnets = {
            workload = {
              name                   = "snet-workload"
              address_prefixes       = ["10.100.1.0/24"]
              network_security_group = {}
            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "subnet_nsg_unknown_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          workload = {
            name = "nsg-workload"
          }
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]
              network_security_group = {
                key = "missing-nsg"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "reserved_nsg_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          bastion-default = {
            name = "nsg-reserved"
          }
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "bastion_nsg_id_with_creation_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        bastion = {
          network_security_group_creation_enabled = true
          network_security_group = {
            id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
          }
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "bastion_nsg_unknown_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          workload = {
            name = "nsg-workload"
          }
        }

        bastion = {
          network_security_group = {
            key = "missing-nsg"
          }
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "bastion_override_with_bastion_nsg_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        bastion = {
          network_security_group_creation_enabled = true
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
          subnets = {
            bastion = {
              name             = "AzureBastionSubnet"
              address_prefixes = ["10.100.250.0/26"]
            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "bastion_external_subnet_nsg_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }

        bastion = {
          subnet_id                               = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-svc/providers/Microsoft.Network/virtualNetworks/vnet-bastion/subnets/AzureBastionSubnet"
          network_security_group_creation_enabled = true
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "bastion_external_subnet_selector_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }

        bastion = {
          subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-svc/providers/Microsoft.Network/virtualNetworks/vnet-bastion/subnets/AzureBastionSubnet"
          network_security_group = {
            id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-svc/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "bastion_nsg_without_id_or_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        bastion = {
          network_security_group = {}
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "bastion_override_with_nsg_selector_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        bastion = {
          network_security_group = {
            id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
          }
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
          subnets = {
            bastion = {
              name             = "AzureBastionSubnet"
              address_prefixes = ["10.100.250.0/26"]
            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]

  providers = {
    azapi   = azapi
    azurerm = azurerm

    random = random
  }
}

run "dns_resolver_nsg_without_id_or_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = true
          sidecar_virtual_network               = true
        }

        private_dns_resolver = {
          network_security_group = {}
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "dns_resolver_nsg_unknown_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = true
          sidecar_virtual_network               = true
        }

        private_dns_resolver = {
          network_security_group = {
            key = "missing-nsg"
          }
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "dns_resolver_override_with_nsg_selector_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = true
          sidecar_virtual_network               = true
        }

        private_dns_resolver = {
          network_security_group = {
            id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
          }
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
          subnets = {
            dns_resolver = {
              name             = "dns-resolver"
              address_prefixes = ["10.100.251.0/28"]
              delegations = [{
                name = "Microsoft.Network.dnsResolvers"
                service_delegation = {
                  name = "Microsoft.Network/dnsResolvers"
                }
              }]
            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "defaults_create_no_network_security_groups" {
  command = apply

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }
      }
    }
  }

  assert {
    condition = (
      length(local.network_security_groups) == 0 &&
      length(module.network_security_groups) == 0 &&
      length(output.network_security_group_resource_ids) == 0
    )
    error_message = "Default configuration must not create any NSGs."
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "managed_nsg_created_and_output" {
  command   = apply
  state_key = "managed_nsg"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }

        network_security_groups = {
          workload = {
            name = "nsg-workload"
          }
        }
      }
    }
  }

  assert {
    condition = (
      keys(module.network_security_groups) == ["hub1-workload"] &&
      local.network_security_groups["hub1-workload"].name == "nsg-workload" &&
      output.network_security_group_resource_ids["hub1-workload"] == module.network_security_groups["hub1-workload"].resource_id &&
      local.network_security_group_ids["hub1-workload"] == module.network_security_groups["hub1-workload"].resource_id
    )
    error_message = "Managed NSG creation, readiness and output ID must agree."
  }

  override_resource {
    target = module.network_security_groups["hub1-workload"].azapi_resource.this
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-workload"
    }
  }

  assert {
    condition     = output.network_security_group_resource_ids["hub1-workload"] == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-workload"
    error_message = "Explicit NSG resource ID verification: managed_nsg_created_and_output"
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "custom_subnet_managed_nsg_key" {
  command   = apply
  state_key = "custom_key"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          workload = {
            name = "nsg-workload"
          }
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]
              network_security_group = {
                key = "workload"
              }
            }
          }
        }
      }
    }
  }

  assert {
    condition = (
      local.subnets["hub1"]["workload"].name == "snet-workload" &&
      toset(local.subnets["hub1"]["workload"].address_prefixes) == toset(["10.100.1.0/24"]) &&
      local.subnets["hub1"]["workload"].network_security_group.id == local.network_security_group_ids["hub1-workload"]
    )
    error_message = "Custom subnet must retain its identity and resolve the managed NSG key."
  }

  override_resource {
    target = module.network_security_groups["hub1-workload"].azapi_resource.this
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-workload"
    }
  }

  assert {
    condition     = module.virtual_network_side_car["hub1"].subnets["workload"].resource.body.properties.networkSecurityGroup.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-workload"
    error_message = "Explicit NSG resource ID verification: custom_subnet_managed_nsg_key"
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "custom_subnet_existing_nsg_id" {
  command   = apply
  state_key = "existing_id"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]
              network_security_group = {
                id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
              }
            }
          }
        }
      }
    }
  }

  assert {
    condition = (
      length(module.network_security_groups) == 0 &&
      local.subnets["hub1"]["workload"].network_security_group.id == var.virtual_hubs["hub1"].sidecar_virtual_network.subnets["workload"].network_security_group.id
    )
    error_message = "Existing NSG ID must pass through without creating a managed NSG."
  }

  assert {
    condition     = module.virtual_network_side_car["hub1"].subnets["workload"].resource.body.properties.networkSecurityGroup.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
    error_message = "Explicit NSG resource ID verification: custom_subnet_existing_nsg_id"
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "bastion_managed_nsg_rules_and_association" {
  command   = apply
  state_key = "bastion_nsg"
  override_resource {
    target = module.bastion_host["hub1"].azapi_resource.bastion[0]
    values = {
      output = { properties = { dnsName = "bastion.example.test" } }
    }
  }

  override_module {
    target = module.bastion_public_ip["hub1"]
    outputs = {
      public_ip_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/pip-bastion"
    }
  }
  override_resource {
    target = module.virtual_network_side_car["hub1"].module.subnet["bastion"].azapi_resource.subnet[0]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-sidecar-test/subnets/AzureBastionSubnet"
    }
  }

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        bastion = {
          network_security_group_creation_enabled = true
          subnet_address_prefix                   = "10.100.250.0/26"
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]
        }
      }
    }
  }

  assert {
    condition = (
      contains(keys(local.network_security_groups), "hub1-bastion-default") &&
      length(local.bastion_network_security_group_rules["hub1"]) == 8 &&
      local.bastion_network_security_group_rules["hub1"].allow_https_inbound.priority == 120 &&
      local.bastion_network_security_group_rules["hub1"].allow_gateway_manager_inbound.priority == 130 &&
      local.bastion_network_security_group_rules["hub1"].allow_azure_load_balancer_inbound.priority == 140 &&
      local.bastion_network_security_group_rules["hub1"].allow_bastion_host_communication_inbound.priority == 150 &&
      local.bastion_network_security_group_rules["hub1"].allow_ssh_rdp_outbound.priority == 100 &&
      local.bastion_network_security_group_rules["hub1"].allow_azure_cloud_outbound.priority == 110 &&
      local.bastion_network_security_group_rules["hub1"].allow_bastion_communication_outbound.priority == 120 &&
      local.bastion_network_security_group_rules["hub1"].allow_http_outbound.priority == 130
    )
    error_message = "Managed Bastion NSG must contain the eight required security rules."
  }

  assert {
    condition = (
      local.subnets["hub1"]["bastion"].name == "AzureBastionSubnet" &&
      local.subnets["hub1"]["bastion"].address_prefixes == ["10.100.250.0/26"] &&
      local.subnets["hub1"]["bastion"].network_security_group.id == local.network_security_group_ids["hub1-bastion-default"]
    )
    error_message = "Generated Bastion subnet must retain its identity and reference the ready NSG."
  }

  override_resource {
    target = module.network_security_groups["hub1-bastion-default"].azapi_resource.this
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-bastion"
    }
  }

  assert {
    condition     = module.virtual_network_side_car["hub1"].subnets["bastion"].resource.body.properties.networkSecurityGroup.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-bastion"
    error_message = "Explicit NSG resource ID verification: bastion_managed_nsg_rules_and_association"
  }

  assert {
    condition = alltrue([
      for key, rule in local.bastion_network_security_group_rules["hub1"] :
      rule.access == "Allow" && rule.source_port_range == "*"
    ])
    error_message = "All eight Bastion NSG rules must allow traffic from any source port."
  }

  assert {
    condition = alltrue([
      for key, expected in {
        allow_https_inbound = {
          direction   = "Inbound"
          protocol    = "Tcp"
          source      = "Internet"
          destination = "*"
          ports       = ["443"]
        }
        allow_gateway_manager_inbound = {
          direction   = "Inbound"
          protocol    = "Tcp"
          source      = "GatewayManager"
          destination = "*"
          ports       = ["443"]
        }
        allow_azure_load_balancer_inbound = {
          direction   = "Inbound"
          protocol    = "Tcp"
          source      = "AzureLoadBalancer"
          destination = "*"
          ports       = ["443"]
        }
        allow_bastion_host_communication_inbound = {
          direction   = "Inbound"
          protocol    = "*"
          source      = "VirtualNetwork"
          destination = "VirtualNetwork"
          ports       = ["5701", "8080"]
        }
        allow_ssh_rdp_outbound = {
          direction   = "Outbound"
          protocol    = "*"
          source      = "*"
          destination = "VirtualNetwork"
          ports       = ["22", "3389"]
        }
        allow_azure_cloud_outbound = {
          direction   = "Outbound"
          protocol    = "Tcp"
          source      = "*"
          destination = "AzureCloud"
          ports       = ["443"]
        }
        allow_bastion_communication_outbound = {
          direction   = "Outbound"
          protocol    = "*"
          source      = "VirtualNetwork"
          destination = "VirtualNetwork"
          ports       = ["5701", "8080"]
        }
        allow_http_outbound = {
          direction   = "Outbound"
          protocol    = "*"
          source      = "*"
          destination = "Internet"
          ports       = ["80"]
        }
        } : (
        local.bastion_network_security_group_rules["hub1"][key].direction == expected.direction &&
        local.bastion_network_security_group_rules["hub1"][key].protocol == expected.protocol &&
        local.bastion_network_security_group_rules["hub1"][key].source_address_prefix == expected.source &&
        local.bastion_network_security_group_rules["hub1"][key].destination_address_prefix == expected.destination &&
        try(
          toset(local.bastion_network_security_group_rules["hub1"][key].destination_port_ranges),
          toset([local.bastion_network_security_group_rules["hub1"][key].destination_port_range])
        ) == toset(expected.ports)
      )
    ])
    error_message = "All eight Bastion NSG rule properties must match the expected traffic requirements."
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "dns_resolver_managed_nsg_key" {
  command   = apply
  state_key = "dns_managed_key"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = true
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          dns = {
            name = "nsg-dns"
          }
        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"
          network_security_group = {
            key = "dns"
          }
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]
        }
      }
    }
  }

  override_resource {
    target = module.network_security_groups["hub1-dns"].azapi_resource.this
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-dns"
    }
  }

  assert {
    condition = (
      local.subnets["hub1"]["dns_resolver"].name == "dns-resolver" &&
      toset(local.subnets["hub1"]["dns_resolver"].address_prefixes) == toset(["10.100.251.0/28"]) &&
      local.subnets["hub1"]["dns_resolver"].network_security_group.id == local.network_security_group_ids["hub1-dns"] &&
      local.network_security_group_ids["hub1-dns"] == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-dns"
    )
    error_message = "Generated DNS Resolver subnet must retain its identity and resolve the managed NSG key."
  }

  assert {
    condition     = module.virtual_network_side_car["hub1"].subnets["dns_resolver"].resource.body.properties.networkSecurityGroup.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-dns"
    error_message = "Explicit NSG resource ID verification: dns_resolver_managed_nsg_key"
  }

  assert {
    condition = contains(
      [
        for delegation in module.virtual_network_side_car["hub1"].subnets["dns_resolver"].resource.body.properties.delegations :
        delegation.properties.serviceName
      ],
      "Microsoft.Network/dnsResolvers"
    )
    error_message = "DNS Resolver delegation preserved: dns_resolver_managed_nsg_key"
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "dns_resolver_existing_nsg_id" {
  command   = apply
  state_key = "dns_existing_id"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = true
          sidecar_virtual_network               = true
        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"
          network_security_group = {
            id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
          }
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]
        }
      }
    }
  }

  assert {
    condition = (
      length(module.network_security_groups) == 0 &&
      local.subnets["hub1"]["dns_resolver"].network_security_group.id == var.virtual_hubs["hub1"].private_dns_resolver.network_security_group.id
    )
    error_message = "DNS Resolver existing NSG ID must pass through without creating an NSG."
  }

  assert {
    condition     = module.virtual_network_side_car["hub1"].subnets["dns_resolver"].resource.body.properties.networkSecurityGroup.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
    error_message = "Explicit NSG resource ID verification: dns_resolver_existing_nsg_id"
  }

  assert {
    condition = contains(
      [
        for delegation in module.virtual_network_side_car["hub1"].subnets["dns_resolver"].resource.body.properties.delegations :
        delegation.properties.serviceName
      ],
      "Microsoft.Network/dnsResolvers"
    )
    error_message = "DNS Resolver delegation preserved: dns_resolver_existing_nsg_id"
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "dns_resolver_same_key_override_preserved" {
  command   = apply
  state_key = "dns_override"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = true
          sidecar_virtual_network               = true
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            dns_resolver = {
              name             = "dns-resolver"
              address_prefixes = ["10.100.251.0/28"]
              network_security_group = {
                id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-override"
              }
              delegations = [{
                name = "Microsoft.Network.dnsResolvers"
                service_delegation = {
                  name = "Microsoft.Network/dnsResolvers"
                }
              }]
            }
          }
        }
      }
    }
  }

  assert {
    condition = (
      local.subnets["hub1"]["dns_resolver"].name == "dns-resolver" &&
      toset(local.subnets["hub1"]["dns_resolver"].address_prefixes) == toset(["10.100.251.0/28"]) &&
      local.subnets["hub1"]["dns_resolver"].network_security_group.id == var.virtual_hubs["hub1"].sidecar_virtual_network.subnets["dns_resolver"].network_security_group.id &&
      length(module.network_security_groups) == 0
    )
    error_message = "User-defined DNS Resolver subnet must take precedence without creating an NSG."
  }

  assert {
    condition = contains(
      [
        for delegation in module.virtual_network_side_car["hub1"].subnets["dns_resolver"].resource.body.properties.delegations :
        delegation.properties.serviceName
      ],
      "Microsoft.Network/dnsResolvers"
    )
    error_message = "DNS Resolver delegation preserved: dns_resolver_same_key_override_preserved"
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "multiple_hubs_nsg_key_isolation" {
  command   = apply
  state_key = "multiple_hub_nsgs"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-east"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }

        network_security_groups = {
          workload = {
            name = "nsg-east"
          }
        }
      }

      hub2 = {
        location          = "westus2"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-west"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }

        network_security_groups = {
          workload = {
            name = "nsg-west"
          }
        }
      }
    }
  }

  override_resource {
    target = module.network_security_groups["hub1-workload"].azapi_resource.this
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-east/providers/Microsoft.Network/networkSecurityGroups/nsg-east"
    }
  }

  override_resource {
    target = module.network_security_groups["hub2-workload"].azapi_resource.this
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-west/providers/Microsoft.Network/networkSecurityGroups/nsg-west"
    }
  }

  assert {
    condition = (
      toset(keys(local.network_security_groups)) == toset(["hub1-workload", "hub2-workload"]) &&
      local.network_security_groups["hub1-workload"].name == "nsg-east" &&
      local.network_security_groups["hub2-workload"].name == "nsg-west" &&
      local.network_security_group_ids["hub1-workload"] != local.network_security_group_ids["hub2-workload"] &&
      toset(keys(output.network_security_group_resource_ids)) == toset(["hub1-workload", "hub2-workload"])
    )
    error_message = "Identical NSG keys in different hubs must resolve to separate resources."
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "flattened_nsg_key_collision_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub-east = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }

        network_security_groups = {
          workload = {
            name = "nsg-east-workload"
          }
        }
      }

      hub = {
        location          = "westus2"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }

        network_security_groups = {
          east-workload = {
            name = "nsg-west-workload"
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "generated_bastion_nsg_key_collision_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub-east = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        bastion = {
          network_security_group_creation_enabled = true
          subnet_address_prefix                   = "10.100.250.0/26"
        }

        sidecar_virtual_network = {
          address_space = ["10.100.0.0/16"]
        }
      }

      hub = {
        location          = "westus2"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }

        network_security_groups = {
          east-bastion-default = {
            name = "nsg-custom"
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "disabled_bastion_nsg_does_not_cause_key_collision" {
  command   = apply
  state_key = "disabled_bastion_collision"

  variables {
    virtual_hubs = {
      hub-east = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }

        bastion = {
          network_security_group_creation_enabled = false
        }
      }

      hub = {
        location          = "westus2"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = false
        }

        network_security_groups = {
          east-bastion-default = {
            name = "nsg-custom"
          }
        }
      }
    }
  }

  override_resource {
    target = module.network_security_groups["hub-east-bastion-default"].azapi_resource.this
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-custom"
    }
  }

  assert {
    condition = (
      length(local.network_security_groups_bastion) == 0 &&
      keys(module.network_security_groups) == ["hub-east-bastion-default"] &&
      local.network_security_groups["hub-east-bastion-default"].name == "nsg-custom" &&
      output.network_security_group_resource_ids["hub-east-bastion-default"] == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-custom"
    )
    error_message = "A disabled automatic Bastion NSG must not prevent a valid user-defined NSG."
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "malformed_subnet_nsg_id_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          "workload" = {
            name = "nsg-workload"


          }
        }

        bastion = {
          subnet_address_prefix = "10.100.250.0/26"

        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"

        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name                   = "snet-workload"
              address_prefixes       = ["10.100.1.0/24"]
              network_security_group = { id = "invalid-nsg-id" }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "bastion_wrong_nsg_resource_type_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          "workload" = {
            name = "nsg-workload"


          }
        }

        bastion = {
          subnet_address_prefix  = "10.100.250.0/26"
          network_security_group = { id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test" }
        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"

        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]

            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "dns_wrong_nsg_resource_type_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = true
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          "workload" = {
            name = "nsg-workload"


          }
        }

        bastion = {
          subnet_address_prefix = "10.100.250.0/26"

        }

        private_dns_resolver = {
          subnet_address_prefix  = "10.100.251.0/28"
          network_security_group = { id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-test" }
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]

            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "invalid_managed_nsg_parent_id_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          "workload" = {
            name      = "nsg-workload"
            parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test"

          }
        }

        bastion = {
          subnet_address_prefix = "10.100.250.0/26"

        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"

        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]

            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "invalid_bastion_nsg_parent_id_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          "workload" = {
            name = "nsg-workload"


          }
        }

        bastion = {
          subnet_address_prefix                   = "10.100.250.0/26"
          network_security_group_creation_enabled = true
          network_security_group_parent_id        = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test"
        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"

        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]

            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "invalid_source_asg_id_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          "workload" = {
            name = "nsg-workload"

            security_rules = {
              test_rule = {
                name                                  = "AllowTest"
                access                                = "Allow"
                direction                             = "Inbound"
                priority                              = 100
                protocol                              = "Tcp"
                source_port_range                     = "*"
                destination_port_range                = "443"
                source_application_security_group_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-test"]
              }
            }
          }
        }

        bastion = {
          subnet_address_prefix = "10.100.250.0/26"

        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"

        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]

            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "invalid_destination_asg_id_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          "workload" = {
            name = "nsg-workload"

            security_rules = {
              test_rule = {
                name                                       = "AllowTest"
                access                                     = "Allow"
                direction                                  = "Inbound"
                priority                                   = 100
                protocol                                   = "Tcp"
                source_port_range                          = "*"
                destination_port_range                     = "443"
                destination_application_security_group_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-test"]
              }
            }
          }
        }

        bastion = {
          subnet_address_prefix = "10.100.250.0/26"

        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"

        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]

            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "empty_subnet_nsg_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          "" = {
            name = "nsg-workload"


          }
        }

        bastion = {
          subnet_address_prefix = "10.100.250.0/26"

        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"

        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name                   = "snet-workload"
              address_prefixes       = ["10.100.1.0/24"]
              network_security_group = { key = "" }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "whitespace_bastion_nsg_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          " " = {
            name = "nsg-workload"


          }
        }

        bastion = {
          subnet_address_prefix  = "10.100.250.0/26"
          network_security_group = { key = " " }
        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"

        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]

            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "empty_dns_nsg_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = true
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          "" = {
            name = "nsg-workload"


          }
        }

        bastion = {
          subnet_address_prefix = "10.100.250.0/26"

        }

        private_dns_resolver = {
          subnet_address_prefix  = "10.100.251.0/28"
          network_security_group = { key = "" }
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]

            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "whitespace_managed_nsg_map_key_rejected" {
  command = plan

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = false
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          " " = {
            name = "nsg-workload"


          }
        }

        bastion = {
          subnet_address_prefix = "10.100.250.0/26"

        }

        private_dns_resolver = {
          subnet_address_prefix = "10.100.251.0/28"

        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

          subnets = {
            workload = {
              name             = "snet-workload"
              address_prefixes = ["10.100.1.0/24"]

            }
          }
        }
      }
    }
  }

  expect_failures = [var.virtual_hubs]
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "bastion_existing_nsg_id" {
  command   = apply
  state_key = "bastion_existing_nsg_id"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }



        bastion = {
          subnet_address_prefix  = "10.100.250.0/26"
          network_security_group = { id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing" }
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

        }
      }
    }
  }

  override_resource {
    target = module.bastion_host["hub1"].azapi_resource.bastion[0]
    values = {
      output = { properties = { dnsName = "bastion.example.test" } }
    }
  }

  override_module {
    target = module.bastion_public_ip["hub1"]
    outputs = {
      public_ip_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/pip-bastion"
    }
  }

  override_resource {
    target = module.virtual_network_side_car["hub1"].module.subnet["bastion"].azapi_resource.subnet[0]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-sidecar-test/subnets/AzureBastionSubnet"
    }
  }



  assert {
    condition = (
      length(module.network_security_groups) == 0 &&
      length(output.network_security_group_resource_ids) == 0 &&
      local.subnets["hub1"]["bastion"].name == "AzureBastionSubnet" &&
      toset(local.subnets["hub1"]["bastion"].address_prefixes) == toset(["10.100.250.0/26"]) &&
      module.virtual_network_side_car["hub1"].subnets["bastion"].resource.body.properties.networkSecurityGroup.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
    )
    error_message = "Bastion NSG association or resource creation count is incorrect."
  }


  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "bastion_managed_nsg_key" {
  command   = apply
  state_key = "bastion_managed_nsg_key"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }

        network_security_groups = {
          custom-bastion = {
            name = "nsg-custom-bastion"
          }
        }

        bastion = {
          subnet_address_prefix  = "10.100.250.0/26"
          network_security_group = { key = "custom-bastion" }
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

        }
      }
    }
  }

  override_resource {
    target = module.bastion_host["hub1"].azapi_resource.bastion[0]
    values = {
      output = { properties = { dnsName = "bastion.example.test" } }
    }
  }

  override_module {
    target = module.bastion_public_ip["hub1"]
    outputs = {
      public_ip_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/pip-bastion"
    }
  }

  override_resource {
    target = module.virtual_network_side_car["hub1"].module.subnet["bastion"].azapi_resource.subnet[0]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-sidecar-test/subnets/AzureBastionSubnet"
    }
  }

  override_resource {
    target = module.network_security_groups["hub1-custom-bastion"].azapi_resource.this
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-custom-bastion"
    }
  }

  assert {
    condition = (
      length(module.network_security_groups) == 1 &&
      length(output.network_security_group_resource_ids) == 1 &&
      local.subnets["hub1"]["bastion"].name == "AzureBastionSubnet" &&
      toset(local.subnets["hub1"]["bastion"].address_prefixes) == toset(["10.100.250.0/26"]) &&
      module.virtual_network_side_car["hub1"].subnets["bastion"].resource.body.properties.networkSecurityGroup.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-custom-bastion"
    )
    error_message = "Bastion NSG association or resource creation count is incorrect."
  }


  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "bastion_subnet_override_nsg_preserved" {
  command   = apply
  state_key = "bastion_subnet_override_nsg_preserved"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }



        bastion = {
          subnet_address_prefix = "10.100.250.0/26"

        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]
          subnets = {
            bastion = {
              name             = "AzureBastionSubnet"
              address_prefixes = ["10.100.250.0/26"]
              network_security_group = {
                id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
              }
            }
          }
        }
      }
    }
  }

  override_resource {
    target = module.bastion_host["hub1"].azapi_resource.bastion[0]
    values = {
      output = { properties = { dnsName = "bastion.example.test" } }
    }
  }

  override_module {
    target = module.bastion_public_ip["hub1"]
    outputs = {
      public_ip_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/pip-bastion"
    }
  }

  override_resource {
    target = module.virtual_network_side_car["hub1"].module.subnet["bastion"].azapi_resource.subnet[0]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-sidecar-test/subnets/AzureBastionSubnet"
    }
  }



  assert {
    condition = (
      length(module.network_security_groups) == 0 &&
      length(output.network_security_group_resource_ids) == 0 &&
      local.subnets["hub1"]["bastion"].name == "AzureBastionSubnet" &&
      toset(local.subnets["hub1"]["bastion"].address_prefixes) == toset(["10.100.250.0/26"]) &&
      module.virtual_network_side_car["hub1"].subnets["bastion"].resource.body.properties.networkSecurityGroup.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-existing"
    )
    error_message = "Bastion NSG association or resource creation count is incorrect."
  }


  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}

run "bastion_custom_nsg_outbound_ports" {
  command   = apply
  state_key = "bastion_custom_nsg_outbound_ports"

  variables {
    virtual_hubs = {
      hub1 = {
        location          = "eastus"
        default_parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"

        enabled_resources = {
          firewall                              = false
          firewall_policy                       = false
          bastion                               = true
          virtual_network_gateway_express_route = false
          virtual_network_gateway_vpn           = false
          private_dns_zones                     = false
          private_dns_resolver                  = false
          sidecar_virtual_network               = true
        }



        bastion = {
          subnet_address_prefix                   = "10.100.250.0/26"
          network_security_group_creation_enabled = true
          network_security_group_outbound_ports   = ["2222", "3390"]
        }

        sidecar_virtual_network = {
          name          = "vnet-sidecar-test"
          address_space = ["10.100.0.0/16"]

        }
      }
    }
  }

  override_resource {
    target = module.bastion_host["hub1"].azapi_resource.bastion[0]
    values = {
      output = { properties = { dnsName = "bastion.example.test" } }
    }
  }

  override_module {
    target = module.bastion_public_ip["hub1"]
    outputs = {
      public_ip_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/pip-bastion"
    }
  }

  override_resource {
    target = module.virtual_network_side_car["hub1"].module.subnet["bastion"].azapi_resource.subnet[0]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-sidecar-test/subnets/AzureBastionSubnet"
    }
  }

  override_resource {
    target = module.network_security_groups["hub1-bastion-default"].azapi_resource.this
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-bastion"
    }
  }

  assert {
    condition = (
      length(module.network_security_groups) == 1 &&
      length(output.network_security_group_resource_ids) == 1 &&
      local.subnets["hub1"]["bastion"].name == "AzureBastionSubnet" &&
      toset(local.subnets["hub1"]["bastion"].address_prefixes) == toset(["10.100.250.0/26"]) &&
      module.virtual_network_side_car["hub1"].subnets["bastion"].resource.body.properties.networkSecurityGroup.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-bastion"
    )
    error_message = "Bastion NSG association or resource creation count is incorrect."
  }

  assert {
    condition = toset(
      local.bastion_network_security_group_rules["hub1"].allow_ssh_rdp_outbound.destination_port_ranges
    ) == toset(["2222", "3390"])
    error_message = "Bastion must preserve custom SSH and RDP outbound ports."
  }
  providers = {
    azapi   = azapi
    azurerm = azurerm
    random  = random
  }
}
