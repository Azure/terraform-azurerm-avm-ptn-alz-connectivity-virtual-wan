# Azure Landing Zones Platform Landing Zone Connnectivity with Virtual WAN

This module deploys a virtual WAN topology aligned to the Azure Landing Zones (ALZ) and Microsoft Cloud Adoption Framework (CAF) for Azure. The module is designed to be used in conjunction with the [Azure Verified Modules](https://aka.ms/AVM) initiative and is part of the [Microsoft Cloud Adoption Framework Azure Landing Zones](https://aka.ms/alz).

This module is leveraged by the [Azure Landing Zones IaC Accelerator](https://aka.ms/alz), head over there to learn more. It is part of the Azure Verified Modules for Platform Landing Zone (ALZ) set of modules.

This module requires Terraform 1.12 or later.

## Customer-owned secured-hub public IPs

Configure `virtual_hubs[hub_key].firewall.ip_configurations` to attach caller-owned public IPs. For example, add this firewall configuration to a hub entry:

```hcl
firewall = {
  ip_configurations = {
    primary = {
      name                 = "internet-primary"
      public_ip_address_id = azapi_resource.public_ips["primary"].id
    }
    secondary = {
      name                 = "internet-secondary"
      public_ip_address_id = azapi_resource.public_ips["secondary"].id
    }
  }
}
```

Keys must be stable and known at plan time; public IP resource IDs and the hub ID can be unknown until apply. Names are explicit, not generated. Configuration names must be unique within a firewall, and public IP IDs must be unique across the configured firewalls, ignoring case.

| `ip_configurations` | `vhub_public_ip_count` | Mode |
| --- | --- | --- |
| Empty or omitted | Omitted or null | Managed, one public IP |
| Empty | Positive integral string | Managed, requested count |
| Nonempty | Omitted, null, or `"0"` | Customer-only |
| Nonempty | Positive count | Rejected: modes cannot be mixed |
| Empty | `"0"` | Rejected: not a no-public-IP mode |

`vhub_public_ip_count` retains its published string type. Negative, fractional and nonnumeric counts are rejected. Existing managed firewalls stay on their original AzureRM 4 resource and diagnostic-setting addresses, including the historical moved-block chain. Their count increases/decreases continue to use AzureRM's retained-address behavior; they do not migrate provider or require user state commands. The module automatically records each firewall's original mode in a state-only `terraform_data` resource.

Customer mode requires a Standard or Premium firewall, a Standard hub, and Standard/Regional static IPv4 public IPs in the same subscription and region. An IP must be unassociated or already associated with this exact firewall. The module reads, but does not own or delete, supplied IP resources. Existing firewall policy references, including `firewall_policy.base_policy_id`, and the original firewall output shapes are preserved. Public-IP outputs contain address strings, not resource IDs.

Customer public IPs must carry a zone set matching the firewall's. The module rejects IPs with no zones at plan time, but an IP whose zones merely *differ* from `firewall.zones` is rejected later by Azure at apply with `AzureFirewallZoneConstraintDoesNotMatchPublicIpAddressZoneConstraint`. Public IPs allocated from a public IP prefix inherit the prefix's zones, so set the prefix zones to match the firewall.

### Deploying a managed hub and a customer-IP hub in the same region

This is the natural comparison and migration-staging topology for this feature, and it requires **explicit** `firewall_policy.name` values on each hub. The default naming convention resolves `fwp-hub-${location}-${sequence}` from a constant sequence, so two hubs sharing a region compute the same firewall policy name and the second apply fails partway with an "already exists" error. Set a distinct `firewall_policy.name` per hub:

```hcl
virtual_hubs = {
  managed = {
    # ...
    firewall_policy = { name = "fwp-managed-${var.location}" }
  }
  customer = {
    # ...
    firewall_policy = { name = "fwp-customer-${var.location}" }
  }
}
```

### Discovery and permissions

Only customer-mode configurations perform subscription firewall inventory. The AzAPI identity needs `Microsoft.Network/azureFirewalls/read` at the firewall subscription, plus read access to the selected hub and public IPs. This inventory distinguishes an existing managed firewall from a fresh customer deployment before Terraform can remove the legacy resource. Matching uses the intended subscription, resource group and firewall name, case-insensitively; a same-name firewall in another resource group is not the target. The firewall name and resource group must therefore be known at plan time: derive them from inputs, not from attributes computed during apply such as a new resource group's `id`. Managed-only configurations perform no new inventory reads and acquire no new inventory permission requirement.

Normal input-value dependencies on newly created resource groups are retained. Discovery does not depend on new public IP or hub IDs. Genuinely deferred inventory or an unresolved target identity cannot be treated as absence: planning stops rather than risking deletion. An explicit, broad `depends_on` on the entire module can defer discovery and is not a substitute for ordinary resource/input dependencies.

### Maintenance

Adding, removing or replacing customer IP entries while keeping at least one entry is a maintenance operation. It is not a zero-downtime guarantee. Keep map keys stable, plan the address/rule changes explicitly, and measure control-plane duration and traffic impact separately. Removing the final customer IP or adding customer IPs to an existing managed firewall is a mode conversion and is blocked. Cross-mode conversion is not supported by this module; disabling/removing the whole firewall remains a destructive operation.

Customer-mode firewall requests use API version `2024-10-01` by default.

## Azure Bastion in a separate virtual network

By default, Azure Bastion is deployed into a generated `AzureBastionSubnet` in the hub's sidecar virtual network. To place Bastion in a dedicated service virtual network instead, create that virtual network and its `AzureBastionSubnet` (at least /26, in the same region as the hub) outside this module, then set `bastion.subnet_id` and connect the virtual network to the hub:

```hcl
virtual_hubs = {
  primary = {
    location = "eastus"
    bastion = {
      subnet_id = azurerm_subnet.bastion.id
    }
    virtual_network_connections = {
      bastion = {
        name                      = "conn-vnet-bastion"
        remote_virtual_network_id = azurerm_virtual_network.bastion.id
      }
    }
  }
}
```

- The module creates the Bastion host and its public IP. It does not create, own or delete the supplied virtual network or subnet.
- The module does not connect the supplied virtual network to the hub. Add it to `virtual_network_connections` if Bastion must reach workloads through the hub.
- When `bastion.subnet_id` is set, Bastion no longer requires `enabled_resources.sidecar_virtual_network`. The private DNS resolver continues to use the sidecar virtual network.
- `bastion.subnet_id` cannot be combined with `bastion.subnet_address_prefix`.
- Setting or changing `bastion.subnet_id` on an existing deployment replaces the Bastion host and removes the generated sidecar `AzureBastionSubnet`. Plan it as a maintenance change.
- Alternatively, set `enabled_resources.bastion = false` and manage Bastion entirely outside this module, connecting its virtual network through `virtual_network_connections`.

## Network security groups for sidecar subnets

Network security group (NSG) creation and association are opt-in. Existing configurations do not create additional NSGs unless explicitly configured.

NSGs can be created per virtual hub using `virtual_hubs[hub_key].network_security_groups`. Custom sidecar subnets, the generated Azure Bastion subnet, and the generated DNS Resolver subnet can reference an existing NSG resource ID or a module-managed NSG key.

### Module-managed network security groups

Configure NSGs in the hub-level `network_security_groups` map:

```hcl
network_security_groups = {
  workload = {
    name = "nsg-workload"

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
  }
}
```

Associate the NSG with a custom sidecar subnet:

```hcl
sidecar_virtual_network = {
  address_space = ["10.101.0.0/16"]

  subnets = {
    workload = {
      name             = "snet-workload"
      address_prefixes = ["10.101.1.0/24"]

      network_security_group = {
        key = "workload"
      }
    }
  }
}
```

The NSG key must reference an entry in the same virtual hub's `network_security_groups` map.

Managed NSGs inherit the virtual hub's location. Their parent resource group can be specified using `parent_id`. When omitted, the module uses the sidecar virtual network parent ID, hub parent ID, or default parent ID, in that order.

NSG-specific tags can be supplied using `tags`. When omitted, the module-level tags are used.

### Existing network security groups

To associate a caller-managed NSG, configure its resource ID instead of a key:

```hcl
network_security_group = {
  id = module.existing_nsg.resource_id
}
```

Set exactly one of `id` or `key` when configuring an NSG association.

The supplied resource ID must identify a valid Azure network security group. An NSG selector key must not be empty or whitespace.

The Virtual WAN module does not create, own or delete an NSG referenced through an existing resource ID.

The caller is responsible for configuring the appropriate security rules on externally managed NSGs and ensuring that they are ready before subnet association.

### Azure Bastion network security group

Enable automatic NSG creation for the module-generated `AzureBastionSubnet`:

```hcl
bastion = {
  network_security_group_creation_enabled = true
}
```

The automatically created NSG includes the eight standard Azure Bastion security rules.

The default outbound SSH and RDP ports are `22` and `3389`. These can be customized:

```hcl
bastion = {
  network_security_group_creation_enabled = true
  network_security_group_outbound_ports   = ["22", "3389", "2222"]
}
```

Optional NSG settings include:

- `network_security_group_name` - Overrides the generated NSG name.
- `network_security_group_parent_id` - Overrides the parent resource group ID.
- `network_security_group_tags` - Overrides the NSG tags.

The default Bastion NSG naming convention can be customized using `default_naming_convention.bastion_network_security_group_name`.

Alternatively, configure `bastion.network_security_group.id` or `bastion.network_security_group.key` to associate an existing or module-managed NSG.

Automatic NSG creation cannot be combined with an explicit NSG selector.

When supplying a custom NSG, ensure that its security rules meet the Azure Bastion requirements.

When overriding the generated Bastion subnet through `sidecar_virtual_network.subnets["bastion"]`, configure the NSG on that subnet instead.

When `bastion.subnet_id` references an external subnet, manage its NSG association outside this module.

### Private DNS Resolver network security group

The generated DNS Resolver subnet supports both NSG resource IDs and managed NSG keys:

```hcl
private_dns_resolver = {
  network_security_group = {
    key = "dns"
  }
}
```

The referenced NSG must exist in the same hub's `network_security_groups` map.

The generated subnet retains its DNS Resolver service delegation.

When overriding the generated DNS Resolver subnet through `sidecar_virtual_network.subnets["dns_resolver"]`, configure the NSG on that subnet instead.

Ensure that the configured NSG rules permit the DNS traffic required by the deployment.

### Naming and outputs

Managed NSGs are identified using `<hub key>-<network security group key>`.

The automatically generated Bastion NSG uses `<hub key>-bastion-default`.

The `bastion-default` key is reserved. Combined NSG keys must be unique across all virtual hubs.

Managed NSG map keys must not be empty or whitespace.

The `network_security_group_resource_ids` output returns the resource IDs of NSGs created by this module. Caller-managed NSGs referenced by ID are not included.

### Deployment and upgrade behavior

NSG associations are included in the subnet resource configuration rather than added through a separate post-deployment association resource.

Module-managed NSGs and their security rules are created before their IDs are used for subnet configuration. This supports deployments subject to policies that require an NSG during subnet creation.

Existing deployments can continue without enabling NSG creation. When opting in on an existing deployment, review the Terraform plan to confirm the intended NSG additions and in-place subnet updates.

Changing security rules or associations can affect network connectivity. Review the configured rules before applying changes.

See the ./examples/network-security-groups for a complete configuration demonstrating the supported association mechanisms.
