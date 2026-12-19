output "vanaheim_vmid" {
  description = "Proxmox container ID"
  value       = proxmox_virtual_environment_container.vanaheim.vm_id
}

output "vanaheim_ip" {
  description = "Static IP address"
  value       = split("/", var.vm_ip_cidr)[0]
}

output "grafana_url" {
  description = "Grafana web UI"
  value       = "https://${split("/", var.vm_ip_cidr)[0]}:3000"
}
