terraform {
  required_version = ">= 1.5"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.60"
    }
    sops = {
      source  = "carlpett/sops"
      version = "~> 1.0"
    }
  }
}

data "sops_file" "secrets" {
  source_file = "${path.module}/secrets.enc.yaml"
}

provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  api_token = data.sops_file.secrets.data["proxmox_api_token"]
  insecure  = true

  ssh {
    agent    = true
    username = "root"
  }
}

resource "proxmox_download_file" "debian_13_lxc" {
  content_type        = "vztmpl"
  datastore_id        = "local"
  node_name           = var.proxmox_node
  url                 = var.lxc_template_url
  overwrite           = false
  overwrite_unmanaged = true
}

resource "proxmox_virtual_environment_container" "vanaheim" {
  description = "Observability — central syslog (rsyslog → Alloy → Loki) with Grafana"
  node_name   = var.proxmox_node
  vm_id       = var.vm_id
  tags        = ["homelab", "logging", "grafana", "loki", "yggdrasil"]

  unprivileged = true
  features {
    nesting = true
  }

  started = true

  startup {
    order    = "2"
    up_delay = "30"
  }

  cpu {
    cores = var.cpu_cores
  }

  memory {
    dedicated = var.memory_mb
    swap      = 0
  }

  disk {
    datastore_id = var.datastore_id
    size         = var.disk_size_gb
  }

  initialization {
    hostname = "vanaheim"

    ip_config {
      ipv4 {
        address = var.vm_ip_cidr
        gateway = var.vm_gateway
      }
    }

    dns {
      servers = [var.vm_gateway]
    }

    user_account {
      keys = [data.sops_file.secrets.data["ssh_public_key"]]
    }
  }

  # Home LAN bridge: house devices (the ISP router) must reach the syslog listener directly,
  # without routing through OPNsense.
  network_interface {
    name     = "eth0"
    bridge   = "vmbr0"
    firewall = true
  }

  operating_system {
    template_file_id = proxmox_download_file.debian_13_lxc.id
    type             = "debian"
  }
}

# Guest firewall — default DROP inbound. Only the syslog source may send logs, and only the
# management IPSet (defined in the proxmox realm) may reach Grafana and SSH.
resource "proxmox_virtual_environment_firewall_options" "vanaheim" {
  node_name    = var.proxmox_node
  container_id = proxmox_virtual_environment_container.vanaheim.vm_id

  enabled       = true
  input_policy  = "DROP"
  output_policy = "ACCEPT"
  dhcp          = false
  ndp           = true
  radv          = false
  macfilter     = true
  ipfilter      = false
  log_level_in  = "nolog"
  log_level_out = "nolog"
}

resource "proxmox_virtual_environment_firewall_rules" "vanaheim" {
  node_name    = var.proxmox_node
  container_id = proxmox_virtual_environment_container.vanaheim.vm_id

  rule {
    type    = "in"
    action  = "ACCEPT"
    comment = "Syslog from network devices"
    source  = var.syslog_source_ip
    dport   = "514"
    proto   = "udp"
    log     = "nolog"
  }

  rule {
    type    = "in"
    action  = "ACCEPT"
    comment = "Grafana (HTTPS)"
    source  = "+yggdrasil-mgt"
    dport   = "3000"
    proto   = "tcp"
    log     = "nolog"
  }

  rule {
    type    = "in"
    action  = "ACCEPT"
    comment = "SSH (Ansible)"
    source  = "+yggdrasil-mgt"
    dport   = "22"
    proto   = "tcp"
    log     = "nolog"
  }

  depends_on = [proxmox_virtual_environment_firewall_options.vanaheim]
}
