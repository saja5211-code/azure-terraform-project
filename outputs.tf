output "resource_group_name" {
  description = "Azure Resource Group name"
  value       = azurerm_resource_group.main.name
}

output "vm_public_ip" {
  description = "Public IP address assigned to the web VM"
  value       = azurerm_public_ip.main.ip_address
}

output "vm_name" {
  description = "Virtual machine name"
  value       = azurerm_linux_virtual_machine.main.name
}

output "docker_image" {
  description = "Container image deployed on the VM"
  value       = var.docker_image
}

output "nic_id" {
  description = "Network interface ID for attaching to the VM"
  value       = azurerm_network_interface.main.id
}
