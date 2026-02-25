#!/bin/bash

# Script để update SSH config sau khi playbook chạy xong
# Usage: ./scripts/update-ssh-config.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANSIBLE_DIR="$(dirname "$SCRIPT_DIR")"
SSH_CONFIG="$HOME/.ssh/config"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}=== Update SSH Config ===${NC}\n"

# Read variables from Ansible
cd "$ANSIBLE_DIR"
SSH_PORT=$(grep "ssh_port:" group_vars/production.yml | awk '{print $2}' | tr -d '"')
SERVER_IP=$(grep "ansible_host:" inventory/production.yml | awk '{print $2}' | head -n1)
DEPLOY_USER=$(grep "deploy_user:" group_vars/production.yml | awk '{print $2}' | tr -d '"')

if [ -z "$SSH_PORT" ] || [ -z "$SERVER_IP" ] || [ -z "$DEPLOY_USER" ]; then
    echo "❌ Cannot read variables from Ansible config"
    exit 1
fi

echo "Server IP: $SERVER_IP"
echo "SSH Port: $SSH_PORT"
echo "Deploy User: $DEPLOY_USER"
echo ""

# Create backup
if [ -f "$SSH_CONFIG" ]; then
    cp "$SSH_CONFIG" "${SSH_CONFIG}.backup.$(date +%Y%m%d_%H%M%S)"
    echo "✅ Backed up existing SSH config"
fi

# Check if ripley entry already exists
if grep -q "Host ripley" "$SSH_CONFIG" 2>/dev/null; then
    echo -e "${YELLOW}⚠️  Entry 'ripley' already exists in SSH config${NC}"
    read -p "Do you want to update it? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        # Remove old entry
        sed -i.bak '/^Host ripley$/,/^$/d' "$SSH_CONFIG"
        echo "✅ Removed old entry"
    else
        echo "Cancelled."
        exit 0
    fi
fi

# Add new entry
cat >> "$SSH_CONFIG" <<EOF

# ElRipley Server (updated after Ansible deployment)
Host ripley
  HostName $SERVER_IP
  User $DEPLOY_USER
  Port $SSH_PORT
  IdentityFile ~/.ssh/ripley1
  IdentitiesOnly yes
  ServerAliveInterval 60
  ServerAliveCountMax 3
EOF

echo ""
echo -e "${GREEN}✅ SSH config updated!${NC}"
echo ""
echo "You can now connect with:"
echo "  ssh ripley"
echo ""
echo "Or test connection:"
echo "  ssh -p $SSH_PORT $DEPLOY_USER@$SERVER_IP"

