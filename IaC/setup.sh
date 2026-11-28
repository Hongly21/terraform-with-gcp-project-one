
#!/bin/bash

set -euo pipefail

echo "Installing required packages..."

sudo apt-get update
sudo apt-get install -y \
    curl \
    gnupg \
    ca-certificates \
    openssh-client \
    jq

if ! command -v terraform >/dev/null 2>&1; then

    echo "Installing Terraform..."

    curl -fsSL https://apt.releases.hashicorp.com/gpg |
        sudo gpg --dearmor --yes \
        -o /usr/share/keyrings/hashicorp-archive-keyring.gpg

    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(. /etc/os-release && echo "$VERSION_CODENAME") main" |
        sudo tee /etc/apt/sources.list.d/hashicorp.list

    sudo apt-get update
    sudo apt-get install -y terraform
fi

terraform version

echo "IaC setup completed!"
