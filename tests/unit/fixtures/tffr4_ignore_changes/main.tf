terraform {
  required_version = ">= 1.9, < 2.0"

  required_providers {
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.12"
    }
  }
}

variable "export_values" {
  type        = list(string)
  description = "The `response_export_values` list handed to both resources. Varied between runs to drive the comparison."
  default     = []
  nullable    = false
}

locals {
  parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
}

resource "azapi_resource" "guarded" {
  name      = "vnet-tffr4-guarded"
  parent_id = local.parent_id
  type      = "Microsoft.Network/virtualNetworks@2024-07-01"
  body = {
    properties = {
      addressSpace = {
        addressPrefixes = ["10.200.0.0/16"]
      }
    }
  }
  location               = "eastus"
  response_export_values = var.export_values
  tags                   = {}

  lifecycle {
    ignore_changes = [
      response_export_values,
    ]
  }
}

resource "azapi_resource" "unguarded" {
  name      = "vnet-tffr4-unguarded"
  parent_id = local.parent_id
  type      = "Microsoft.Network/virtualNetworks@2024-07-01"
  body = {
    properties = {
      addressSpace = {
        addressPrefixes = ["10.201.0.0/16"]
      }
    }
  }
  location               = "eastus"
  response_export_values = var.export_values
  tags                   = {}
}

output "guarded_response_export_values" {
  description = "The `response_export_values` Terraform settled on for the resource that silences the attribute."
  value       = azapi_resource.guarded.response_export_values
}

output "unguarded_response_export_values" {
  description = "The `response_export_values` Terraform settled on for the control resource."
  value       = azapi_resource.unguarded.response_export_values
}
