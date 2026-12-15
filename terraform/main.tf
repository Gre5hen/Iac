data "yandex_compute_image" "ubuntu" {
  family    = var.image_family
  folder_id = "standard-images"
}

# Virtual network

resource "yandex_vpc_network" "network" {
  name = "${var.project_name}-network"
}

resource "yandex_vpc_subnet" "subnet" {
  name           = "${var.project_name}-subnet"
  zone           = var.zone
  network_id     = yandex_vpc_network.network.id
  v4_cidr_blocks = [var.subnet_cidr]
}

resource "yandex_vpc_subnet" "worker_subnet" {
  name           = "${var.project_name}-worker-subnet"
  zone           = var.worker_zone
  network_id     = yandex_vpc_network.network.id
  v4_cidr_blocks = [var.worker_subnet_cidr]
}

# Security group

resource "yandex_vpc_security_group" "security" {
  name       = "${var.project_name}-security"
  network_id = yandex_vpc_network.network.id

  # External SSH access
  ingress {
    protocol       = "TCP"
    description    = "SSH access"
    v4_cidr_blocks = [var.allowed_cidr]
    port           = 22
  }

  # External application access
  ingress {
    protocol       = "TCP"
    description    = "Flask application NodePort"
    v4_cidr_blocks = [var.allowed_cidr]
    port           = 30080
  }

  # Internal Kubernetes communication
  ingress {
    protocol    = "ANY"
    description = "Internal cluster traffic"

    v4_cidr_blocks = [
      var.subnet_cidr,
      var.worker_subnet_cidr
    ]
  }

  # Outgoing traffic
  egress {
    protocol       = "ANY"
    description    = "Allow outgoing traffic"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

# Virtual machine configuration

locals {
  nodes = {
    master = {
      cores     = var.master_cores
      memory    = var.master_memory
      zone      = var.zone
      subnet_id = yandex_vpc_subnet.subnet.id
    }

    worker = {
      cores     = var.worker_cores
      memory    = var.worker_memory
      zone      = var.worker_zone
      subnet_id = yandex_vpc_subnet.worker_subnet.id
    }
  }
}

# Virtual machines

resource "yandex_compute_instance" "nodes" {
  for_each = local.nodes

  name        = "${var.project_name}-${each.key}"
  hostname    = each.key
  zone        = each.value.zone
  platform_id = var.platform_id

  allow_stopping_for_update = true

  resources {
    cores         = each.value.cores
    memory        = each.value.memory
    core_fraction = var.core_fraction
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.disk_size
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id = each.value.subnet_id
    nat       = true
    security_group_ids = [
      yandex_vpc_security_group.security.id
    ]
  }

  scheduling_policy {
    preemptible = false
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${trimspace(file(pathexpand(var.ssh_public_key_path)))}"
  }
}

# Ansible inventory generation

resource "local_file" "ansible_inventory" {
  filename = "${path.module}/../ansible/inventory.ini"

  file_permission = "0644"

  content = <<-EOT
    [control_plane]
    master ansible_host=${yandex_compute_instance.nodes["master"].network_interface[0].nat_ip_address} private_ip=${yandex_compute_instance.nodes["master"].network_interface[0].ip_address}

    [workers]
    worker ansible_host=${yandex_compute_instance.nodes["worker"].network_interface[0].nat_ip_address} private_ip=${yandex_compute_instance.nodes["worker"].network_interface[0].ip_address}

    [kubernetes:children]
    control_plane
    workers

    [kubernetes:vars]
    ansible_user=${var.ssh_user}
    ansible_ssh_private_key_file=${pathexpand(var.ssh_private_key_path)}
  EOT
}