#!/bin/bash

# Script để tạo vault.yml từ .env.example files
# Usage: ./scripts/create-vault.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANSIBLE_DIR="$(dirname "$SCRIPT_DIR")"
VAULT_FILE="$ANSIBLE_DIR/secrets/vault.yml"
VAULT_TEMPLATE="$ANSIBLE_DIR/secrets/vault.yml.template"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Ansible Vault Creator ===${NC}\n"

# Check if .env.example files exist
BACKEND_ENV="../.env.exmaple.be"
FRONTEND_ENV="../.env.exmaple.fe"

if [ ! -f "$BACKEND_ENV" ]; then
    echo -e "${RED}Error: $BACKEND_ENV not found!${NC}"
    echo "Please make sure you're running this from the ansible directory"
    exit 1
fi

# Copy template
if [ ! -f "$VAULT_FILE" ]; then
    echo -e "${YELLOW}Creating vault.yml from template...${NC}"
    cp "$VAULT_TEMPLATE" "$VAULT_FILE"
else
    echo -e "${YELLOW}vault.yml already exists. Backing up...${NC}"
    cp "$VAULT_FILE" "${VAULT_FILE}.backup.$(date +%Y%m%d_%H%M%S)"
fi

# Function to extract value from .env file
extract_env_value() {
    local key=$1
    local file=$2
    grep "^${key}=" "$file" 2>/dev/null | cut -d'=' -f2- | sed 's/^"//;s/"$//' | tr -d '\n'
}

# Function to generate random password
generate_password() {
    openssl rand -base64 32 | tr -d '\n'
}

echo -e "\n${GREEN}Extracting values from .env.example files...${NC}\n"

# Extract values from backend .env
cd "$(dirname "$BACKEND_ENV")"

# Database passwords - generate new strong passwords for production
echo -e "${YELLOW}Generating strong passwords for production...${NC}"
POSTGRES_PASS=$(generate_password)
REDIS_PASS=$(generate_password)
MONGODB_PASS=$(generate_password)

# Application secrets - generate new for production
JWT_SECRET=$(generate_password)
ENCRYPTION_KEY=$(generate_password)

# Extract from .env.example (for reference, but we'll use generated for production)
OLD_POSTGRES_PASS=$(extract_env_value "POSTGRES_PASSWORD" "$BACKEND_ENV")
OLD_REDIS_PASS=$(extract_env_value "REDIS_PASSWORD" "$BACKEND_ENV")
OLD_JWT_SECRET=$(extract_env_value "JWT_SECRET_KEY" "$BACKEND_ENV")
OLD_ENCRYPTION_KEY=$(extract_env_value "ENCRYPTION_KEY" "$BACKEND_ENV" | cut -d' ' -f1)

# Extract Facebook credentials
FB_APP_ID=$(extract_env_value "FB_APP_ID" "$BACKEND_ENV")
FB_APP_SECRET=$(extract_env_value "FB_APP_SECRET" "$BACKEND_ENV")
FB_WEBHOOK_TOKEN=$(extract_env_value "FB_WEBHOOK_VERIFY_TOKEN" "$BACKEND_ENV")

# Extract AWS credentials
AWS_ACCESS_KEY=$(extract_env_value "AWS_ACCESS_KEY_ID" "$BACKEND_ENV")
AWS_SECRET_KEY=$(extract_env_value "AWS_SECRET_ACCESS_KEY" "$BACKEND_ENV")
AWS_BUCKET=$(extract_env_value "AWS_BUCKET_NAME" "$BACKEND_ENV")

# Extract OpenAI key (optional)
OPENAI_KEY=$(extract_env_value "OPENAI_API_KEY" "$BACKEND_ENV")

cd "$ANSIBLE_DIR"

# Create vault.yml with extracted values
cat > "$VAULT_FILE" <<EOF
---
# Ansible Vault Encrypted Secrets
# Generated automatically from .env.example files
# 
# To encrypt: ansible-vault encrypt secrets/vault.yml
# To edit: ansible-vault edit secrets/vault.yml
# To view: ansible-vault view secrets/vault.yml

# Database Passwords (generated strong passwords for production)
vault_postgres_password: "${POSTGRES_PASS}"
vault_redis_password: "${REDIS_PASS}"
vault_mongodb_password: "${MONGODB_PASS}"

# Application Secrets (generated strong secrets for production)
vault_jwt_secret_key: "${JWT_SECRET}"
vault_encryption_key: "${ENCRYPTION_KEY}"

# Facebook Credentials
vault_fb_app_id: "${FB_APP_ID}"
vault_fb_app_secret: "${FB_APP_SECRET}"
vault_fb_webhook_verify_token: "${FB_WEBHOOK_TOKEN}"

# AWS Credentials
vault_aws_access_key_id: "${AWS_ACCESS_KEY}"
vault_aws_secret_access_key: "${AWS_SECRET_KEY}"
vault_aws_bucket_name: "${AWS_BUCKET}"

# OpenAI API Key (optional)
vault_openai_api_key: "${OPENAI_KEY}"

# Application URLs
vault_backend_url: "https://be.elripley.com"
vault_allowed_frontend_urls: "https://elripley.com,https://www.elripley.com"
vault_frontend_redirect_url: "https://elripley.com"
EOF

echo -e "\n${GREEN}✓ vault.yml created successfully!${NC}\n"

echo -e "${YELLOW}Summary:${NC}"
echo "  - Database passwords: Generated new strong passwords"
echo "  - JWT & Encryption keys: Generated new strong secrets"
echo "  - Facebook credentials: Extracted from .env.example"
echo "  - AWS credentials: Extracted from .env.example"
echo "  - OpenAI key: Extracted from .env.example"
echo ""

echo -e "${YELLOW}⚠️  IMPORTANT:${NC}"
echo "  - Passwords và secrets đã được generate mới (mạnh hơn)"
echo "  - Bạn có thể edit vault.yml nếu muốn dùng values cũ"
echo "  - Sau đó encrypt: ${GREEN}ansible-vault encrypt secrets/vault.yml${NC}"
echo ""

read -p "Do you want to encrypt the vault file now? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo -e "\n${YELLOW}Encrypting vault.yml...${NC}"
    ansible-vault encrypt "$VAULT_FILE"
    echo -e "\n${GREEN}✓ vault.yml encrypted successfully!${NC}"
    echo -e "\n${YELLOW}Remember the vault password! You'll need it to run playbooks.${NC}"
else
    echo -e "\n${YELLOW}You can encrypt later with:${NC}"
    echo "  ansible-vault encrypt secrets/vault.yml"
fi

echo -e "\n${GREEN}Done!${NC}"

