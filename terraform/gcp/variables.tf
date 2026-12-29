variable "project_id" {
  description = "GCP Project ID for Seal Mode C-Lite deployment"
  type        = string
}

variable "deployment_name" {
  description = "Prefix for all Seal Mode C-Lite GCP resources"
  type        = string
  default     = "seal-mode-c-lite"
}

variable "region" {
  description = "GCP region supporting Intel TDX / AMD SEV-SNP and L4 GPUs"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP zone"
  type        = string
  default     = "us-central1-a"
}

variable "tee_type" {
  description = "CPU-TEE silicon backend: TDX (c3-standard-4) or SEV_SNP (n2d-standard-4)"
  type        = string
  default     = "TDX"

  validation {
    condition     = contains(["TDX", "SEV_SNP"], var.tee_type)
    error_message = "tee_type must be either TDX or SEV_SNP."
  }
}

variable "gpu_machine_type" {
  description = "Ordinary non-CC GPU offload instance type (default: 1x NVIDIA L4)"
  type        = string
  default     = "g2-standard-4"
}
