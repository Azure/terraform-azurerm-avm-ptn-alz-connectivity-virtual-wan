locals {
  timeouts = {
    create = var.timeouts.create != null ? var.timeouts.create : "60m"
    read   = var.timeouts.read != null ? var.timeouts.read : "5m"
    update = var.timeouts.update != null ? var.timeouts.update : "60m"
    delete = var.timeouts.delete != null ? var.timeouts.delete : "60m"
  }
}
