
#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

echo "Installing dependencies..."

sudo apt-get update
sudo apt-get install -y ansible python3 openssh-client jq

echo "Installing Ansible Collection..."

ansible-galaxy collection install community.docker

ansible --version

echo "CaC setup completed!"
