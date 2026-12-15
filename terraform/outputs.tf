output "master_public_ip" {
  description = "Control plane public IP address"
  value       = yandex_compute_instance.nodes["master"].network_interface[0].nat_ip_address
}

output "master_private_ip" {
  description = "Control plane private IP address"
  value       = yandex_compute_instance.nodes["master"].network_interface[0].ip_address
}

output "worker_public_ip" {
  description = "Worker public IP address"
  value       = yandex_compute_instance.nodes["worker"].network_interface[0].nat_ip_address
}

output "worker_private_ip" {
  description = "Worker private IP address"
  value       = yandex_compute_instance.nodes["worker"].network_interface[0].ip_address
}

output "application_url" {
  description = "Flask application URL after deployment"
  value       = "http://${yandex_compute_instance.nodes["worker"].network_interface[0].nat_ip_address}:30080"
}

output "master_ssh_command" {
  description = "SSH command for control plane"
  value       = "ssh ${var.ssh_user}@${yandex_compute_instance.nodes["master"].network_interface[0].nat_ip_address}"
}

output "worker_ssh_command" {
  description = "SSH command for worker"
  value       = "ssh ${var.ssh_user}@${yandex_compute_instance.nodes["worker"].network_interface[0].nat_ip_address}"
}

output "inventory_path" {
  description = "Generated Ansible inventory"
  value       = local_file.ansible_inventory.filename
}