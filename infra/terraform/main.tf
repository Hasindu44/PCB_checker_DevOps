terraform {
  required_version = ">= 1.6"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

# A resource group is a folder in Azure that holds everything for this project.
# Deleting it (terraform destroy) removes everything inside and stops all costs.
resource "azurerm_resource_group" "main" {
  name     = "${var.project}-rg"
  location = var.location
}

# The Kubernetes cluster (AKS). Azure manages the control plane for free;
# you pay only for the worker node VM(s).
resource "azurerm_kubernetes_cluster" "main" {
  name                = "${var.project}-aks"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  dns_prefix          = var.project
  sku_tier            = "Free"

  default_node_pool {
    name       = "system"
    node_count = var.node_count
    vm_size    = var.node_vm_size
  }

  identity {
    type = "SystemAssigned"
  }
}
