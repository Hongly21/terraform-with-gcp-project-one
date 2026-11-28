
#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

# Install required packages
sudo apt-get update
sudo apt-get install -y jq openssh-client

# SSH configuration
SSH_USER="ubuntu"
SSH_KEY="$HOME/.ssh/gcp_key"

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

# Generate SSH key if not exists
if [ ! -f "$SSH_KEY" ]; then
    ssh-keygen -t ed25519 -f "$SSH_KEY" -C ubuntu -N ""
fi

# Get VM information from Terraform
VM_DETAILS=$(terraform -chdir=../IaC output -json vm_details)

# Generate SSH aliases
for MACHINE in machine1 machine2 machine3; do

    IP=$(echo "$VM_DETAILS" | jq -er \
        --arg name "$MACHINE" '.[$name].public_ip')

    cat <<EOF
Host $MACHINE
    HostName $IP
    User $SSH_USER
    IdentityFile $SSH_KEY
    IdentitiesOnly yes
    StrictHostKeyChecking accept-new
    ConnectTimeout 10

EOF

done > "$HOME/.ssh/gcp-machines.conf"

# Include generated SSH configuration
touch "$HOME/.ssh/config"

if ! grep -Fxq "Include ~/.ssh/gcp-machines.conf" "$HOME/.ssh/config"; then
    {
        echo "Include ~/.ssh/gcp-machines.conf"
        cat "$HOME/.ssh/config"
    } > "$HOME/.ssh/config.tmp"

    mv "$HOME/.ssh/config.tmp" "$HOME/.ssh/config"
fi

# Set permissions
chmod 600 "$HOME/.ssh/config"
chmod 600 "$HOME/.ssh/gcp-machines.conf"
chmod 600 "$SSH_KEY"

echo "SSH configuration completed!"

# Test SSH connections
for MACHINE in machine1 machine2 machine3; do
    echo "Testing $MACHINE..."
    ssh -o BatchMode=yes "$MACHINE" hostname
done

echo "All SSH connections successful!"
