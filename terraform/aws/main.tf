terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.50.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

resource "aws_vpc" "seal_vpc" {
  cidr_block           = "10.43.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "${var.deployment_name}-vpc" }
}

resource "aws_subnet" "seal_private" {
  vpc_id            = aws_vpc.seal_vpc.id
  cidr_block        = "10.43.1.0/24"
  availability_zone = "${var.aws_region}a"
  tags              = { Name = "${var.deployment_name}-private-subnet" }
}

resource "aws_security_group" "seal_internal_sg" {
  name        = "${var.deployment_name}-internal-sg"
  description = "Internal Mode C-Lite CPU-TEE to GPU worker traffic"
  vpc_id      = aws_vpc.seal_vpc.id

  ingress {
    from_port = 8443
    to_port   = 9000
    protocol  = "tcp"
    self      = true
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Trusted CPU-TEE Coordinator (AWS AMD SEV-SNP)
resource "aws_instance" "seal_cpu_tee" {
  ami                    = var.ubuntu_ami_id
  instance_type          = var.cpu_tee_instance_type
  subnet_id              = aws_subnet.seal_private.id
  vpc_security_group_ids = [aws_security_group.seal_internal_sg.id]
  key_name               = var.key_name

  cpu_options {
    amd_sev_snp = "enabled"
  }

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name           = "${var.deployment_name}-cpu-tee-sev-snp"
    SealMode       = "MODE_C_LITE"
    SealFailClosed = "true"
  }
}

# Untrusted Ordinary Non-CC GPU Worker (NVIDIA L4 via g6.xlarge)
resource "aws_instance" "seal_gpu_worker" {
  ami                    = var.ubuntu_ami_id
  instance_type          = var.gpu_instance_type
  subnet_id              = aws_subnet.seal_private.id
  vpc_security_group_ids = [aws_security_group.seal_internal_sg.id]
  key_name               = var.key_name

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name           = "${var.deployment_name}-gpu-worker"
    SealWorkerRole = "UNTRUSTED_BULK_MAC"
  }
}
