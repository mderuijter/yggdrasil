variable "proxmox_endpoint" {
  description = "Proxmox API endpoint URL (e.g. https://192.168.x.x:8006)"
  type        = string
}

variable "proxmox_node" {
  description = "Proxmox node name"
  type        = string
  default     = "yggdrasil"
}

variable "vm_id" {
  description = "Proxmox container ID"
  type        = number
}

variable "datastore_id" {
  description = "Proxmox datastore for container rootfs (ZFS SSD pool)"
  type        = string
  default     = "local-zfs"
}

variable "lxc_template_url" {
  description = "URL to Debian 13 LXC root filesystem tarball (vztmpl)"
  type        = string
}

variable "vm_ip_cidr" {
  description = "Static IP address with CIDR prefix on the home LAN (e.g. 192.168.x.x/24)"
  type        = string
}

variable "vm_gateway" {
  description = "Default gateway for the container"
  type        = string
}

variable "syslog_source_ip" {
  description = "IP/CIDR allowed to send syslog (UDP 514) to the container — the ISP router"
  type        = string
}

variable "cpu_cores" {
  description = "Number of CPU cores"
  type        = number
  default     = 2
}

variable "memory_mb" {
  description = "Memory in MB"
  type        = number
  default     = 2048
}

variable "disk_size_gb" {
  description = "Root filesystem size in GB (Loki chunks + rsyslog archive live here)"
  type        = number
  default     = 32
}
