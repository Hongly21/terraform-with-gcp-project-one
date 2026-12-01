#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

SSH_USER="ubuntu"
SSH_KEY="$HOME/.ssh/gcp_key"

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

if [ ! -f "$SSH_KEY" ]; then
    echo "ERROR: SSH private key not found!"
    exit 1
fi

# Get VM information from Terraform
VM_DETAILS=$(terraform -chdir=../IaC output -json vm_details)

# Generate SSH configuration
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

# Configure SSH include
touch "$HOME/.ssh/config"

if ! grep -Fxq "Include ~/.ssh/gcp-machines.conf" "$HOME/.ssh/config"; then

    {
        echo "Include ~/.ssh/gcp-machines.conf"
        cat "$HOME/.ssh/config"
    } > "$HOME/.ssh/config.tmp"

    mv "$HOME/.ssh/config.tmp" "$HOME/.ssh/config"

fi

chmod 600 "$HOME/.ssh/config"
chmod 600 "$HOME/.ssh/gcp-machines.conf"
chmod 600 "$SSH_KEY"

echo "SSH configuration completed!"

cat "$HOME/.ssh/gcp-machines.conf"

# Test SSH connections
for MACHINE in machine1 machine2 machine3; do

    echo "Waiting for $MACHINE..."

    CONNECTED=false

    for ATTEMPT in $(seq 1 30); do

        if ssh -o BatchMode=yes "$MACHINE" hostname; then
            CONNECTED=true
            break
        fi

        sleep 10

    done

    if [ "$CONNECTED" != "true" ]; then
        echo "ERROR: Cannot connect to $MACHINE"
        exit 1
    fi

done

echo "All SSH connections successful!"