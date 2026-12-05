terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

provider "yandex" {
  service_account_key_file = "/var/lib/jenkins/key.json"
  cloud_id                 = var.yc_cloud_id
  folder_id                = var.yc_folder_id
}

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2004-lts"
}

resource "yandex_compute_instance" "vms" {
  for_each = toset(["build", "stage"])

  name        = "diploma-${each.key}-vm"
  platform_id = "standard-v3"
  zone        = each.key == "build" ? "ru-central1-e" : "ru-central1-a"

  resources {
    cores  = 2
    memory = each.key == "build" ? 4 : 2
  }

  scheduling_policy {
    preemptible = true
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = 20
    }
  }

  network_interface {
    subnet_id = each.key == "build" ? var.yc_subnet_id_e : var.yc_subnet_id_a
    nat       = true
  }

  metadata = {
    user-data = <<-EOF
      #cloud-config
      users:
        - name: ubuntu
          groups: sudo
          shell: /bin/bash
          sudo: ['ALL=(ALL) NOPASSWD:ALL']
          ssh_authorized_keys:
            - ${file(var.ssh_key_path)}
    EOF
  }
}

resource "local_file" "ansible_inventory" {
  content = <<-EOF
    [build]
    ${yandex_compute_instance.vms["build"].network_interface.0.nat_ip_address}

    [stage]
    ${yandex_compute_instance.vms["stage"].network_interface.0.nat_ip_address}

    [all:vars]
    ansible_user=ubuntu
    ansible_ssh_private_key_file=/var/lib/jenkins/.ssh/id_rsa
  EOF
  filename = "${path.module}/../ansible/hosts.ini"
}

output "stage_url" {
  value = "http://${yandex_compute_instance.vms["stage"].network_interface.0.nat_ip_address}:8080"
}
