
#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

# SSH configuration
SSH_USER="${SSH_USER:-}"
if [ -z "$SSH_USER" ]; then
    echo "ERROR: Set SSH_USER to the login name authorized on the VMs." >&2
    exit 1
fi

if [ -z "${SSH_KEY:-}" ]; then
    if [ -r "$HOME/.ssh/google_compute_engine" ]; then
        SSH_KEY="$HOME/.ssh/google_compute_engine"
    else
        SSH_KEY="$HOME/.ssh/id_ed25519"
    fi
fi

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

if ! command -v jq >/dev/null 2>&1; then
    echo "ERROR: jq is required. Install it with: sudo apt-get install jq" >&2
    exit 1
fi

if [ ! -r "$SSH_KEY" ]; then
    echo "ERROR: SSH private key not found at $SSH_KEY" >&2
    echo "Create or authorize an SSH key, or set SSH_KEY to the private key that can log in to all three VMs." >&2
    exit 1
fi

# Read current VM addresses from the existing Terraform state.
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
