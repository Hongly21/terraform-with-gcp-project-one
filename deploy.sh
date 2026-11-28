
#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

PROJECT_DIR=$(pwd)

echo "================================="
echo "Starting IaC and CaC Deployment"
echo "================================="

# Check GCP credentials
if [ ! -s "$PROJECT_DIR/credentials/adc.json" ]; then
    echo "ERROR: credentials/adc.json not found!"
    exit 1
fi

chmod 600 "$PROJECT_DIR/credentials/adc.json"

# Phase 1: IaC
echo "Phase 1: Infrastructure Setup"

cd "$PROJECT_DIR/IaC"

bash setup.sh

terraform init
terraform validate
terraform plan -out=tfplan

# Do not silently recreate VMs if the saved state says they should already exist.
if [ -s "$PROJECT_DIR/IaC/terraform.tfstate" ]; then
    if ! PLAN_HAS_VM_CHANGES=$(terraform show -json tfplan | jq -r '
      [
        .resource_changes[]?
        | select(.address | startswith("google_compute_instance.vms["))
        | select(any(.change.actions[]; . == "create" or . == "delete"))
      ]
      | (length > 0)
      | tostring
    '); then
        echo "ERROR: Could not safely inspect the Terraform plan; refusing to apply it." >&2
        exit 1
    fi

    if [ "$PLAN_HAS_VM_CHANGES" = "true" ]; then
        echo "ERROR: This plan creates or deletes a VM while an existing Terraform state file is present." >&2
        echo "Check the Google Cloud project and VM status, then review the plan manually before applying." >&2
        exit 1
    fi
fi

read -r -p "Apply this Terraform plan? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Deployment cancelled."
    exit 1
fi

terraform apply tfplan
rm -f tfplan

# Phase 2: SSH Configuration
echo "Phase 2: SSH Configuration"

# Phase 3: CaC
echo "Phase 3: Ansible Configuration"

cd "$PROJECT_DIR/CaC"

bash setup.sh
bash setup-ssh.sh

ansible all -m ping

ansible-playbook site.yml --syntax-check
ansible-playbook site.yml --ask-become-pass

# Phase 4: Verification
echo "Phase 4: Verify Services"

ansible all -b --ask-become-pass -m command -a "docker ps"

echo "================================="
echo "Deployment Completed!"
echo "================================="
