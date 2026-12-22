locals {
  bgp_connection_bodies = {
    for key, value in var.bgp_connections : key => {
      properties = merge(
        {
          peerAsn = value.peer_asn
          peerIp  = value.peer_ip
        },
        try(value.virtual_network_connection_id, null) != null && try(value.virtual_network_connection_id, "") != "" ? {
          hubVirtualNetworkConnection = { id = value.virtual_network_connection_id }
        } : {},
      )
    }
  }
}
