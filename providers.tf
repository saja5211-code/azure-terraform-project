terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-cloud-website-tfstate"
    storage_account_name = "stcloudwebstate01"
    container_name       = "tfstate"
    key                  = "cloud-website.tfstate"
  }
}

provider "azurerm" {
  features {}
}
