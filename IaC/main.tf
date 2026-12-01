terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }
}

# Configure the Google provider using the service-account credentials file.
provider "google" {
  credentials = file(var.credentials_file)
  project     = var.project_id
  zone        = var.zone
  region      = var.region
}

variable "instances" {
  description = "Configuration for each VM"
  type = map(object({
    machine_type = string
    disk_size    = number
    disk_type    = string
    image        = string
  }))

  default = {
    # Machine 1
    machine1 = {
      machine_type = "e2-standard-2"
      disk_size    = 40
      disk_type    = "pd-balanced"
      image        = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
    }

    # Machines 2 and 3 are workers 
    machine2 = {
      machine_type = "e2-standard-2"
      disk_size    = 20
      disk_type    = "pd-balanced"
      image        = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
    }

    machine3 = {
      machine_type = "e2-standard-2"
      disk_size    = 20
      disk_type    = "pd-standard"
      image        = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
    }
  }
}

resource "google_compute_instance" "vms" {
  for_each                  = var.instances
  name                      = each.key
  machine_type              = each.value.machine_type
  zone                      = var.zone
  allow_stopping_for_update = true

  tags = ["ssh", "http-server"]

  metadata = {
  ssh-keys = "ubuntu:${trimspace(file(pathexpand("~/.ssh/gcp_key.pub")))}"
}

  boot_disk {
    initialize_params {
      image = each.value.image
      size  = each.value.disk_size
      type  = each.value.disk_type
    }
  }
network_interface {
  network = var.network

  access_config {
    nat_ip = google_compute_address.vm_ips[each.key].address
  }
}


  labels = {
    environment = "dev"
    managed_by  = "terraform"
  }
}

# Allow SSH from the internet. Restrict 0.0.0.0/0 to a specific public IP for production.
resource "google_compute_firewall" "ssh" {
  name    = "allow-ssh"
  network = var.network

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["ssh"]
}

# Allow HTTP traffic to machines 2 and 3 and allow Google load-balancer health checks.
resource "google_compute_firewall" "http" {
  name    = "allow-http-load-balancer"
  network = var.network

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["http-server"]
}

# instance group used by the load balancer.
resource "google_compute_instance_group" "workers" {
  name = "worker-instance-group"
  zone = var.zone

  instances = [
    google_compute_instance.vms["machine2"].self_link,
    google_compute_instance.vms["machine3"].self_link
  ]

  named_port {
    name = "http"
    port = 80
  }
}

# Check that each worker is serving HTTP on port 80.
resource "google_compute_health_check" "workers" {
  name                = "worker-http-health-check"
  check_interval_sec  = 5
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 2

  http_health_check {
    port         = 80
    request_path = "/"
  }
}

# Route traffic from the load balancer to the worker instance group.
resource "google_compute_backend_service" "workers" {
  name                  = "worker-backend-service"
  protocol              = "HTTP"
  port_name             = "http"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  health_checks         = [google_compute_health_check.workers.id]

  backend {
    group = google_compute_instance_group.workers.id
  }
}

resource "google_compute_url_map" "workers" {
  name            = "worker-url-map"
  default_service = google_compute_backend_service.workers.id
}

resource "google_compute_target_http_proxy" "workers" {
  name    = "worker-http-proxy"
  url_map = google_compute_url_map.workers.id
}

# Global forwarding rule provides the external IP and port 80 for the load balancer.
resource "google_compute_global_forwarding_rule" "workers" {
  name                  = "worker-http-forwarding-rule"
  target                = google_compute_target_http_proxy.workers.id
  port_range            = "80"
  load_balancing_scheme = "EXTERNAL"
}

resource "google_compute_address" "vm_ips" {
  for_each = var.instances

  name   = "${each.key}-public-ip"
  region = var.region
}


