
#!/bin/bash

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

echo "Installing dependencies..."

sudo apt-get update
sudo apt-get install -y ansible python3 openssh-client jq

ansible-galaxy collection install community.docker

echo "Checking required tools..."

command -v gcloud >/dev/null
command -v terraform >/dev/null

echo "Reading Terraform outputs..."

VM_DETAILS=$(terraform -chdir=../IaC output -json vm_details)
SSH_COMMANDS=$(terraform -chdir=../IaC output -json ssh_commands)

IP1=$(echo "$VM_DETAILS" | jq -er '.machine1.public_ip')
IP2=$(echo "$VM_DETAILS" | jq -er '.machine2.public_ip')
IP3=$(echo "$VM_DETAILS" | jq -er '.machine3.public_ip')

SSH_USER=$(whoami)
SSH_KEY="$HOME/.ssh/google_compute_engine"

echo "Configuring SSH access..."

for machine in machine1 machine2 machine3; do
    SSH_COMMAND=$(echo "$SSH_COMMANDS" |
        jq -er --arg name "$machine" '.[$name]')

    read -r -a CMD <<< "$SSH_COMMAND"

    CMD[3]="$SSH_USER@$machine"

    "${CMD[@]}" \
        --ssh-key-file="$SSH_KEY" \
        --quiet \
        --command="hostname"
done

echo "Generating Ansible inventory..."

cat > inventory.ini <<EOF
[jenkins]
machine1 ansible_host=$IP1

[sonarqube]
machine2 ansible_host=$IP2

[nexus]
machine3 ansible_host=$IP3

[devops:children]
jenkins
sonarqube
nexus

[devops:vars]
ansible_user=$SSH_USER
ansible_ssh_private_key_file=$SSH_KEY
ansible_python_interpreter=/usr/bin/python3
EOF

chmod 600 "$SSH_KEY"

echo "Testing Ansible connections..."

ansible all -m ping

echo "CaC setup completed successfully!"
