# Seal Mode C-Lite — Push-Button Reference Architecture

**Provable cryptographic protection against a malicious Ring-0 GPU driver using a commodity CPU Confidential VM (Intel TDX / AMD SEV-SNP) + an ordinary non-confidential GPU — at a fraction of H100/B200 Confidential GPU cost.**

---

## 1. Architecture Overview

```text
+-------------------------------------------------------------------+
|  TRUSTED BOUNDARY: Commodity CPU-TEE (Intel TDX / AMD SEV-SNP)    |
|  - Verified via hardware attestation quote (/sys/kernel/config/tsm|
|  - Runs Seal's tiny O(d log d) coordinator:                       |
|      * Per-pass CSPRNG (s^(t), pi^(t), R^(t))                     |
|      * 2-of-2 Z/16Z A_cpu share generation                        |
|      * M_out^-1 + Decoy-Subspace projection + WB-NN-GF syndrome   |
|      * OEM lease/metering check & Ed25519+ML-DSA receipt signing  |
|      * Zero-kernel-driver EDR/SIEM signed webhook telemetry       |
+---------------------------------+---------------------------------+
                                  |  Masked / dynamically rotated
                                  |  B_gpu tiles + x_tilde (E=0, Cov=0)
                                  v
+-------------------------------------------------------------------+
|  UNTRUSTED ACCELERATOR: Ordinary Non-CC GPU (L4 / L40S / A100 /   |
|  RTX 4090 / RTX 5090)                                             |
|  - Executes bulk quantized GEMM/MACs                              |
|  - Even a fully compromised Ring-0 GPU driver sees zero cross-    |
|    pass correlation (Cov = 0) and zero plaintext weights (TVD = 0)|
+-------------------------------------------------------------------+
```

### Explicit Security Boundary
- **Proven against passive/logging Ring-0 GPU driver & PCIe bus snooping:** Because the per-pass CSPRNG seed $(s^{(t)}, \pi^{(t)}, R^{(t)})$ and `A_cpu` never leave the silicon-encrypted CPU-TEE, each share has $\mathrm{TVD}=0$ and cross-pass tile covariance is identically zero (machine-checked in Lean 4 `L1`–`L26`).
- **Active GPU output tampering:** Caught by the CPU-TEE's decoy-subspace syndrome check and Freivalds $p^{-4}$ verification.
- **No Ring-0 kernel driver required:** Deploys cleanly on locked-down enterprise Linux fleets with CrowdStrike/SentinelOne EDR via user-space direct-syscall posture + signed OCSF/CEF webhook alerts.

---

## 2. Hardware Economics & TCO Cost Comparison (Mode C-Lite vs. Confidential GPU)

Generated from [cost_comparison_and_ciso_report.py](scripts/cost_comparison_and_ciso_report.py) using standard on-demand cloud list pricing (USD/hr, 24x7 annual = 8,760 hrs):

| Deployment Architecture | CPU-TEE Node | GPU Accelerator | Est. Hourly (USD/hr) | Est. Annual / Node (USD) | Savings vs. H100 CC | Provable GPU-Driver Secrecy |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| **Seal Mode C-Lite (GCP TDX + L4)** | `c3-standard-4` (Intel TDX) | `g2-standard-4` (1x NVIDIA L4 24GB) | **$1.06** | **$9,286** | **7.7x cheaper (87%)** | **Yes (CPU-TEE + Dynamic Geometry)** |
| **Seal Mode C-Lite (AWS SEV-SNP + L4)** | `c6a.xlarge` (AMD SEV-SNP) | `g6.xlarge` (1x NVIDIA L4 24GB) | **$0.98** | **$8,585** | **8.3x cheaper (88%)** | **Yes (CPU-TEE + Dynamic Geometry)** |
| **Seal Mode C-Lite (GCP SEV-SNP + L40S)** | `n2d-standard-4` (AMD SEV-SNP) | 1x NVIDIA L40S 48GB | **$2.15** | **$18,834** | **3.8x cheaper (74%)** | **Yes (CPU-TEE + Dynamic Geometry)** |
| **Seal Mode C-Lite (On-Prem TDX + RTX 4090)** | 1x Commodity TDX/SEV-SNP Host | 1x Consumer RTX 4090 24GB (amortized 3yr) | **$0.38** | **$3,329** | **21.4x cheaper (95%)** | **Yes (CPU-TEE + Dynamic Geometry)** |
| **Fortanix + NVIDIA Mode C-Full (Baseline)** | Confidential VM Host | 1x NVIDIA H100 80GB Confidential GPU | **$8.15** | **$71,394** | *Baseline (1.0x)* | Yes (Silicon GPU-CC) |

*Run `python3 scripts/cost_comparison_and_ciso_report.py --format markdown` to regenerate with custom fleet sizes or negotiated cloud discounts.*

---

## 3. Push-Button Deployment

### Option A: Docker Compose (Local or Existing TDX / SEV-SNP Host)
```bash
cd docker
docker compose -f docker-compose.mode-c-lite.yml up -d --build
```

### Option B: GCP Terraform (Intel TDX `c3-standard-4` or AMD SEV-SNP `n2d-standard-4` + L4 GPU)
```bash
cd terraform/gcp
terraform init
terraform apply -var="project_id=YOUR_GCP_PROJECT" -var="tee_type=TDX"
```

### Option C: AWS Terraform (AMD SEV-SNP `c6a.xlarge` + `g6.xlarge` GPU)
```bash
cd terraform/aws
terraform init
terraform apply -var="aws_region=us-east-1" -var="key_name=YOUR_KEY"
```

### Option D: AWS CloudFormation (1-Click Stack)
```bash
aws cloudformation deploy \
  --template-file cloudformation/aws-mode-c-lite.yaml \
  --stack-name seal-mode-c-lite \
  --capabilities CAPABILITY_NAMED_IAM \
  --parameter-overrides KeyName=YOUR_KEY
```

### Generate CISO Attestation & CART Security Scorecard
```bash
python3 scripts/cost_comparison_and_ciso_report.py \
  --ciso-report /tmp/seal_ciso_scorecard.json \
  --tee-vendor INTEL_TDX \
  --gpu-model "NVIDIA L4"
```
