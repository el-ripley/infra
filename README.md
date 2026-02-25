# Ansible Security Hardening & Deployment Setup

Dự án Ansible để setup VPS DigitalOcean với security hardening toàn diện và deploy applications.

## Mục đích

- Security hardening toàn diện (firewall, SSH, fail2ban)
- Clone 2 repos từ GitLab vào `/var/deploy`
- Cài đặt Docker, Docker Compose, Python3, Poetry
- Tạo non-root user cho deployment
- Đảm bảo server không bị compromise

## Cấu trúc dự án

```
ansible/
├── playbooks/
│   ├── site.yml                    # Main playbook (chạy tất cả)
│   ├── security-hardening.yml      # Chỉ security hardening
│   ├── deploy-apps.yml             # Chỉ deploy applications
│   └── verify.yml                  # Verification tasks
├── roles/
│   ├── security/                   # Firewall, SSH, fail2ban
│   ├── system/                     # System packages
│   ├── deploy-user/                # Non-root user setup
│   ├── docker/                     # Docker & Docker Compose
│   ├── python/                      # Python3 & Poetry
│   ├── git/                        # Git setup & clone repos
│   ├── env-files/                  # Create .env files
│   └── fix-security/               # Fix security issues in code
├── inventory/
│   └── production.yml              # Server inventory
├── group_vars/
│   ├── production.yml              # Production variables
│   └── production.yml.template     # Template
├── secrets/
│   ├── vault.yml                   # Encrypted secrets (tạo từ template)
│   └── vault.yml.template          # Template cho vault
└── ansible.cfg                     # Ansible configuration
```

## Yêu cầu

- Ansible >= 2.9
- SSH access đến server với root user
- SSH key `~/.ssh/ripley1` và `~/.ssh/ripley1.pub` đã setup
- GitLab SSH key `~/.ssh/brucevllaine93_rsa` đã có

## Setup ban đầu

### 1. Tạo và encrypt Vault file

**Cách đơn giản nhất (Khuyến nghị):**

```bash
cd ansible
./scripts/create-vault.sh
```

Script này sẽ tự động:
- Extract values từ `.env.exmaple.be` và `.env.exmaple.fe`
- Generate passwords mạnh mới cho production
- Tạo file `secrets/vault.yml`
- Hỏi bạn có muốn encrypt ngay không

**Cách thủ công:**

Xem chi tiết trong [VAULT_GUIDE.md](VAULT_GUIDE.md)

### 2. Cấu hình variables

Edit `group_vars/production.yml` để set:
- `ssh_port`: Custom SSH port (không dùng 22)
- Các variables khác nếu cần

### 3. Kiểm tra inventory

Edit `inventory/production.yml` nếu cần thay đổi server IP hoặc SSH key path.

## Sử dụng

### Bước 1: Kiểm tra trước khi chạy

```bash
cd ansible
./scripts/pre-flight-check.sh
```

Script này sẽ kiểm tra:
- Vault file đã được encrypt chưa
- Vault password file có chưa
- SSH keys có đúng không
- Ansible đã cài chưa
- Có kết nối được server không

### Bước 2: Review cấu hình

Kiểm tra và chỉnh sửa nếu cần:
```bash
# Đổi SSH port (QUAN TRỌNG!)
vim group_vars/production.yml
# Tìm dòng: ssh_port: 2222
# Đổi thành port khác (ví dụ: 2223, 2224, ...)
```

### Bước 3: Chạy playbook

**Chạy toàn bộ setup:**
```bash
ansible-playbook playbooks/site.yml
```

Nếu đã lưu password vào `.vault_password`, không cần `--ask-vault-pass` nữa!

### Chỉ chạy security hardening

```bash
ansible-playbook playbooks/security-hardening.yml
```

### Chỉ deploy applications

```bash
ansible-playbook playbooks/deploy-apps.yml --ask-vault-pass
```

### Verification sau khi deploy

```bash
ansible-playbook playbooks/verify.yml
```

### Chạy với tags cụ thể

```bash
# Chỉ security
ansible-playbook playbooks/site.yml --tags security --ask-vault-pass

# Chỉ docker
ansible-playbook playbooks/site.yml --tags docker --ask-vault-pass

# Chỉ git và repos
ansible-playbook playbooks/site.yml --tags git,repos --ask-vault-pass
```

## Variables quan trọng

### Trong `group_vars/production.yml`:

- `ssh_port`: SSH port (mặc định: 2222) - **QUAN TRỌNG: Đổi port này!**
- `deploy_user`: User để deploy (mặc định: deployer)
- `deploy_base_dir`: Directory chứa repos (mặc định: /var/deploy)

### Trong `secrets/vault.yml` (encrypted):

Tất cả secrets phải được fill:
- Database passwords
- JWT secret key
- Encryption key
- Facebook credentials
- AWS credentials
- etc.

## Security Features

1. **Firewall (UFW)**
   - Chỉ allow: SSH (custom port), HTTP (80), HTTPS (443)
   - Default deny all incoming

2. **SSH Hardening**
   - Custom port (không phải 22)
   - Disable root login
   - Disable password authentication
   - Only SSH key authentication
   - MaxAuthTries: 3

3. **Fail2ban**
   - SSH jail với custom port
   - Nginx jail
   - Ban time: 1 hour

4. **Kernel Security**
   - IP forwarding disabled
   - ICMP redirects disabled
   - TCP SYN cookies enabled
   - Log martians enabled

5. **System Updates**
   - Automatic security updates enabled
   - rkhunter for rootkit detection

## Sau khi deploy

### 1. Test SSH connection

```bash
ssh -p <ssh_port> deployer@<server_ip>
```

### 2. Kiểm tra firewall

```bash
ssh -p <ssh_port> deployer@<server_ip> "sudo ufw status verbose"
```

### 3. Kiểm tra fail2ban

```bash
ssh -p <ssh_port> deployer@<server_ip> "sudo fail2ban-client status"
```

### 4. Kiểm tra repos

```bash
ssh -p <ssh_port> deployer@<server_ip> "ls -la /var/deploy/"
```

### 5. Kiểm tra .env files

```bash
ssh -p <ssh_port> deployer@<server_ip> "ls -la /var/deploy/*/.env"
```

## Troubleshooting

### SSH connection failed

- Kiểm tra firewall đã allow SSH port chưa
- Kiểm tra SSH key permissions: `chmod 600 ~/.ssh/ripley1`
- Kiểm tra SSH config trên server

### Git clone failed

- Kiểm tra GitLab SSH key đã được copy chưa
- Test SSH connection đến GitLab: `ssh -T git@brucevllaine93`

### Vault password issues

- Đảm bảo đã encrypt vault file: `ansible-vault encrypt secrets/vault.yml`
- Sử dụng `--ask-vault-pass` khi chạy playbook

## Lưu ý quan trọng

1. **ĐỔI SSH PORT** trong `group_vars/production.yml` trước khi chạy!
2. **TẠO VÀ ENCRYPT VAULT FILE** trước khi chạy!
3. **KIỂM TRA SSH KEY** đã có và có quyền truy cập server
4. **BACKUP** trước khi chạy trên production server
5. **TEST** trên staging server trước nếu có thể

## Liên hệ

Nếu có vấn đề, kiểm tra logs và verify tasks.

