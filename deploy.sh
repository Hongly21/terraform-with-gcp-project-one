#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

PROJECT_DIR=$(pwd)
SSH_KEY="$HOME/.ssh/gcp_key"
DOMAIN="lorvengroth.cfd"

echo "========================================"
echo "     DEVOPS MINI PROJECT DEPLOYMENT"
echo "========================================"

# Check GCP credentials
if [ ! -s "$PROJECT_DIR/IaC/credentials/adc.json" ]; then
    echo "ERROR: adc.json not found!"
    exit 1
fi

chmod 600 "$PROJECT_DIR/IaC/credentials/adc.json"

# Phase 1: Install dependencies
echo "[1/8] Installing dependencies..."

cd "$PROJECT_DIR/IaC"

bash setup.sh

sudo apt-get install -y dnsutils

# Phase 2: Generate SSH key
echo "[2/8] Generating SSH key..."

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

if [ ! -f "$SSH_KEY" ]; then
    ssh-keygen -t ed25519 \
        -f "$SSH_KEY" \
        -C ubuntu \
        -N ""
fi

if [ ! -f "$SSH_KEY.pub" ]; then
    ssh-keygen -y -f "$SSH_KEY" > "$SSH_KEY.pub"
fi

chmod 600 "$SSH_KEY"
chmod 644 "$SSH_KEY.pub"

# Phase 3: Terraform
echo "[3/8] Creating GCP infrastructure..."

terraform init
terraform validate
terraform plan -out=tfplan

read -r -p "Apply Terraform plan? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    rm -f tfplan
    echo "Deployment cancelled."
    exit 1
fi

terraform apply tfplan
rm -f tfplan

# Get public IPs
VM_DETAILS=$(terraform output -json vm_details)

JENKINS_IP=$(echo "$VM_DETAILS" | jq -er '.machine1.public_ip')
SONARQUBE_IP=$(echo "$VM_DETAILS" | jq -er '.machine2.public_ip')
NEXUS_IP=$(echo "$VM_DETAILS" | jq -er '.machine3.public_ip')

# Phase 4: SSH and Ansible
echo "[4/8] Configuring SSH and Ansible..."

cd "$PROJECT_DIR/CaC"

bash setup.sh
bash setup-ssh.sh

ansible all -m ping

# Phase 5: Deploy services
echo "[5/8] Deploying services and Nginx..."

ansible-playbook main.yml --syntax-check
ansible-playbook main.yml

ansible all -b -m command -a "docker ps"

# Phase 6: Cloudflare DNS
echo "[6/8] Cloudflare DNS configuration..."

echo ""
echo "========================================"
echo "       COPY THESE IPs TO CLOUDFLARE"
echo "========================================"

printf "%-12s %-15s %-18s\n" "TYPE" "NAME" "PUBLIC IP"

printf "%-12s %-15s %-18s\n" "A" "jenkins" "$JENKINS_IP"
printf "%-12s %-15s %-18s\n" "A" "sonarqube" "$SONARQUBE_IP"
printf "%-12s %-15s %-18s\n" "A" "nexus" "$NEXUS_IP"

echo ""
echo "Domain: $DOMAIN"
echo "Proxy status: DNS only"
echo "TTL: Auto"
echo "Dashboard: https://dash.cloudflare.com"
echo "========================================"

read -r -p "Press Enter after adding DNS records..."

# Phase 7: Verify DNS
echo "[7/8] Verifying DNS records..."

wait_for_dns() {

    local HOST="$1"
    local EXPECTED_IP="$2"

    for ATTEMPT in $(seq 1 60); do

        if dig +short +time=2 +tries=1 @1.1.1.1 "$HOST" A |
            grep -Fxq "$EXPECTED_IP"; then

            echo "SUCCESS: $HOST -> $EXPECTED_IP"
            return 0

        fi

        echo "Waiting for DNS: $HOST..."
        sleep 10

    done

    echo "ERROR: DNS verification failed for $HOST"
    return 1
}

wait_for_dns "jenkins.$DOMAIN" "$JENKINS_IP"
wait_for_dns "sonarqube.$DOMAIN" "$SONARQUBE_IP"
wait_for_dns "nexus.$DOMAIN" "$NEXUS_IP"

# Phase 8: Configure HTTPS
echo "[8/8] Configuring HTTPS..."

read -r -p "Enter your email for SSL certificates: " SSL_EMAIL

if [ -z "$SSL_EMAIL" ]; then
    echo "ERROR: Email is required."
    exit 1
fi

ansible-playbook playbooks/ssl.yml \
    --extra-vars "ssl_email=$SSL_EMAIL"

# Final result
echo ""
echo "========================================"
echo "        DEPLOYMENT COMPLETED"
echo "========================================"

echo "Jenkins:"
echo "https://jenkins.$DOMAIN"
echo "IP: $JENKINS_IP"

echo ""

echo "SonarQube:"
echo "https://sonarqube.$DOMAIN"
echo "IP: $SONARQUBE_IP"

echo ""

echo "Nexus:"
echo "https://nexus.$DOMAIN"
echo "IP: $NEXUS_IP"

echo "========================================"