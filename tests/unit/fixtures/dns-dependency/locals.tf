locals {
  sidecar_virtual_networks_enabled          = { hub = true }
  private_dns_zones_enabled                 = { hub = true }
  hub_virtual_networks_resource_group_names = { hub = "rg-test" }
  hub_virtual_networks_subscription_ids     = { hub = "00000000-0000-0000-0000-000000000001" }
  default_names                             = { hub = { private_dns_resolver_name = "pdr-test" } }
}
