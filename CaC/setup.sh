
#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

echo "Installing dependencies..."

if ! command -v apt-get >/dev/null 2>&1; then
    echo "ERROR: This setup script is for Ubuntu or another apt-based Linux system." >&2
    exit 1
fi

sudo apt-get update
sudo apt-get install -y ansible python3 openssh-client jq

echo "Installing Ansible Collection..."

ansible-galaxy collection install community.docker

ansible --version

echo "CaC setup completed!"
