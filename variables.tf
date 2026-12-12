variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "belgiumcentral"
}

variable "resource_group_name" {
  description = "Name of the Azure Resource Group"
  type        = string
  default     = "rg-cloud-website-team"
}

variable "admin_username" {
  description = "Admin username for the Linux virtual machine"
  type        = string
  default     = "azureuser"
}

variable "vm_size" {
  description = "Size of the Azure Virtual Machine"
  type        = string
  default     = "Standard_B2als_v2"
}

variable "docker_image" {
  description = "Docker Hub image and tag for the web application"
  type        = string
  default     = "israa58600/cloud-website:latest"
}

variable "environment" {
  description = "Deployment environment name"
  type        = string
  default     = "production"
}

variable "ssh_public_key" {
  description = "SSH public key for Linux virtual machine access"
  type        = string
}
