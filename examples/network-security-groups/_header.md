# Virtual WAN with Network Security Groups

This example demonstrates opt-in network security group (NSG) creation and association for Virtual WAN sidecar subnets.

The example deploys a single Virtual WAN hub with:

- An automatically generated Bastion NSG containing the standard Bastion security rules.
- A module-managed DNS Resolver NSG referenced using a hub-local key.
- A caller-managed workload NSG referenced using its Azure resource ID.

NSGs are associated as part of subnet creation rather than through a separate post-deployment association.

The module does not create NSGs by default. Existing deployments can retain their current configuration without opting into the new functionality.

The workload NSG is managed outside the Virtual WAN module, although it is created by this example.

This example deploys billable Azure resources, including a Virtual Hub and Azure Bastion.
