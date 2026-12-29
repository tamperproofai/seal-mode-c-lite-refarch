variable "aws_region" {
  description = "AWS region supporting AMD SEV-SNP (c6a) and L4 GPUs (g6)"
  type        = string
  default     = "us-east-1"
}

variable "deployment_name" {
  description = "Prefix for AWS Mode C-Lite resources"
  type        = string
  default     = "seal-mode-c-lite"
}

variable "ubuntu_ami_id" {
  description = "UEFI-enabled Ubuntu 24.04 AMI ID for AMD SEV-SNP"
  type        = string
  default     = "ami-0e2c8caa4b6378d8c"
}

variable "cpu_tee_instance_type" {
  description = "AWS AMD SEV-SNP Confidential VM instance type"
  type        = string
  default     = "c6a.xlarge"
}

variable "gpu_instance_type" {
  description = "Ordinary non-CC GPU worker instance type (1x NVIDIA L4)"
  type        = string
  default     = "g6.xlarge"
}

variable "key_name" {
  description = "EC2 SSH key pair name"
  type        = string
}
