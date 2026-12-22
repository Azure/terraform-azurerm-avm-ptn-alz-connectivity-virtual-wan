locals {
  retry = var.retry == null ? null : {
    error_message_regex = var.retry.error_message_regex != null ? var.retry.error_message_regex : [
      "ReferencedResourceNotProvisioned",
      "UpdateGatewayInProgress",
      "CannotDeleteVirtualHubWhenItIsInUse",
      "InUseVirtualWanCannotBeDeleted",
    ]
    interval_seconds     = var.retry.interval_seconds != null ? var.retry.interval_seconds : 10
    max_interval_seconds = var.retry.max_interval_seconds != null ? var.retry.max_interval_seconds : 180
  }
}
