# Output VM details for SSH and infrastructure management.
output "vm_details" {
  value = {
    for name, vm in google_compute_instance.vms :
    name => {
      id         = vm.id
      name       = vm.name
      private_ip = vm.network_interface[0].network_ip
      public_ip  = vm.network_interface[0].access_config[0].nat_ip
      machine    = vm.machine_type
    }
  }
}

# Output the public IP for the worker load balancer.
output "load_balancer_ip" {
  description = "Public IP address of the HTTP load balancer"
  value       = google_compute_global_forwarding_rule.workers.ip_address
}

# Output SSH commands for convenient local access.
output "ssh_commands" {
  description = "SSH commands for all provisioned machines"
  value = {
    for name, vm in google_compute_instance.vms :
    name => "gcloud compute ssh ${vm.name} --zone=${var.zone} --project=${var.project_id}"
  }
}
