output "cpu_tee_instance_id" {
  description = "EC2 Instance ID of the AMD SEV-SNP coordinator"
  value       = aws_instance.seal_cpu_tee.id
}

output "cpu_tee_private_ip" {
  description = "Private IP of the AMD SEV-SNP coordinator"
  value       = aws_instance.seal_cpu_tee.private_ip
}

output "gpu_worker_private_ip" {
  description = "Private IP of the untrusted GPU bulk MAC worker"
  value       = aws_instance.seal_gpu_worker.private_ip
}
