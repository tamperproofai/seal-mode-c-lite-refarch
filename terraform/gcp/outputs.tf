output "cpu_tee_instance_name" {
  description = "Name of the Intel TDX / AMD SEV-SNP coordinator VM"
  value       = google_compute_instance.seal_cpu_tee.name
}

output "cpu_tee_private_ip" {
  description = "Private IP of the CPU-TEE coordinator"
  value       = google_compute_instance.seal_cpu_tee.network_interface[0].network_ip
}

output "gpu_worker_private_ip" {
  description = "Private IP of the untrusted non-CC GPU bulk MAC worker"
  value       = google_compute_instance.seal_gpu_worker.network_interface[0].network_ip
}

output "confidential_compute_backend" {
  description = "Active silicon CPU-TEE backend"
  value       = local.cvm_conf_type
}
