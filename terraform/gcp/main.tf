terraform {
  required_version = ">= 1.6.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.30.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

locals {
  cvm_machine_type = var.tee_type == "TDX" ? "c3-standard-4" : "n2d-standard-4"
  cvm_conf_type    = var.tee_type == "TDX" ? "TDX" : "SEV_SNP"
}

resource "google_compute_network" "seal_vpc" {
  name                    = "${var.deployment_name}-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "seal_subnet" {
  name          = "${var.deployment_name}-subnet"
  ip_cidr_range = "10.42.0.0/24"
  region        = var.region
  network       = google_compute_network.seal_vpc.id
}

resource "google_compute_firewall" "seal_internal" {
  name    = "${var.deployment_name}-allow-internal"
  network = google_compute_network.seal_vpc.name

  allow {
    protocol = "tcp"
    ports    = ["8443", "9000"]
  }

  source_ranges = ["10.42.0.0/24"]
}

# Trusted CPU-TEE Coordinator (Intel TDX or AMD SEV-SNP)
resource "google_compute_instance" "seal_cpu_tee" {
  name         = "${var.deployment_name}-cpu-tee"
  machine_type = local.cvm_machine_type
  zone         = var.zone

  confidential_instance_config {
    enable_confidential_compute = true
    confidential_instance_type  = local.cvm_conf_type
  }

  scheduling {
    on_host_maintenance = "TERMINATE"
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size  = 50
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.seal_subnet.id
  }

  metadata = {
    seal-mode         = "MODE_C_LITE"
    seal-arch-privacy = "2"
    seal-fail-closed  = "1"
    seal-gpu-worker   = google_compute_instance.seal_gpu_worker.network_interface[0].network_ip
  }

  metadata_startup_script = <<-EOT
    #!/usr/bin/env bash
    set -euo pipefail
    test -d /sys/kernel/config/tsm/report || echo "WARN: configfs-tsm not mounted"
    echo "Seal Mode C-Lite CPU-TEE (${local.cvm_conf_type}) ready"
  EOT

  tags = ["seal-cpu-tee"]
}

# Untrusted Ordinary Non-CC GPU Worker (NVIDIA L4)
resource "google_compute_instance" "seal_gpu_worker" {
  name         = "${var.deployment_name}-gpu-worker"
  machine_type = var.gpu_machine_type
  zone         = var.zone

  scheduling {
    on_host_maintenance = "TERMINATE"
  }

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size  = 100
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.seal_subnet.id
  }

  metadata = {
    seal-worker-role = "UNTRUSTED_BULK_MAC"
  }

  tags = ["seal-gpu-worker"]
}
