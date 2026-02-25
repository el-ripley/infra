#!/bin/bash

# Script để lưu vault password vào file (chỉ dùng cho local development)
# ⚠️ KHÔNG commit file này vào git!

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANSIBLE_DIR="$(dirname "$SCRIPT_DIR")"
PASSWORD_FILE="$ANSIBLE_DIR/.vault_password"

echo "⚠️  LƯU Ý: File password này chỉ dùng cho local development"
echo "⚠️  KHÔNG commit file .vault_password vào git!"
echo ""

read -sp "Nhập vault password: " VAULT_PASS
echo ""

read -sp "Xác nhận lại password: " VAULT_PASS_CONFIRM
echo ""

if [ "$VAULT_PASS" != "$VAULT_PASS_CONFIRM" ]; then
    echo "❌ Passwords không khớp!"
    exit 1
fi

echo "$VAULT_PASS" > "$PASSWORD_FILE"
chmod 600 "$PASSWORD_FILE"

echo "✅ Password đã được lưu vào: $PASSWORD_FILE"
echo ""
echo "✅ Đã cấu hình trong ansible.cfg để tự động đọc password!"
echo ""
echo "Bây giờ bạn có thể chạy playbook mà KHÔNG CẦN nhập password:"
echo "  ansible-playbook playbooks/site.yml"
echo ""
echo "⚠️  File .vault_password đã được thêm vào .gitignore (không commit vào git)"

