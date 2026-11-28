
#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

PROJECT_DIR=$(pwd)

echo "================================="
echo "Starting IaC and CaC Deployment"
echo "================================="

# Check GCP credentials
if [ ! -s "$PROJECT_DIR/IaC/credentials/adc.json" ]; then
    echo "ERROR: adc.json not found!"
    exit 1
fi

chmod 600 "$PROJECT_DIR/IaC/credentials/adc.json"

# Phase 1: IaC
echo "Phase 1: Infrastructure Setup"

cd "$PROJECT_DIR/IaC"

bash setup.sh

terraform init
terraform validate
terraform plan -out=tfplan

read -r -p "Apply this Terraform plan? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Deployment cancelled."
    exit 1
fi

terraform apply tfplan
rm -f tfplan

# Phase 2: SSH Key
echo "Phase 2: SSH Configuration"

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

if [ ! -f "$HOME/.ssh/gcp_key" ]; then
    ssh-keygen -t ed25519 \
        -f "$HOME/.ssh/gcp_key" \
        -C ubuntu \
        -N ""
fi

echo "SSH Public Key:"
ssh-keygen -y -f "$HOME/.ssh/gcp_key" |
    sed 's/$/ ubuntu/'

echo "Make sure this public key is added to GCP Metadata."

read -r -p "Press Enter when SSH key is configured..."

# Phase 3: CaC
echo "Phase 3: Ansible Configuration"

cd "$PROJECT_DIR/CaC"

bash setup.sh
bash setup-ssh.sh

ansible all -m ping

ansible-playbook site.yml --syntax-check
ansible-playbook site.yml

# Phase 4: Verification
echo "Phase 4: Verify Services"

ansible all -b -m command -a "docker ps"

echo "================================="
echo "Deployment Completed!"
echo "================================="
