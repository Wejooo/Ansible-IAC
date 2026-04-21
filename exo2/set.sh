#!/bin/bash
# ============================================================
# Script de génération du TP3 - Terraform + Ansible + Nginx
# Usage : bash setup-tp3.sh
# ============================================================

set -e

PROJECT_DIR="FIACK-TP3"

echo "==> Création du dossier $PROJECT_DIR/"
mkdir -p "$PROJECT_DIR/ansible"
cd "$PROJECT_DIR"

# ------------------------------------------------------------
# main.tf
# ------------------------------------------------------------
echo "==> main.tf"
cat > main.tf <<'EOF'
terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }
}

provider "aws" {
  region = var.aws_region
}
EOF

# ------------------------------------------------------------
# variables.tf
# ------------------------------------------------------------
echo "==> variables.tf"
cat > variables.tf <<'EOF'
variable "aws_region" {
  description = "Région AWS"
  type        = string
  default     = "us-east-1"
}

variable "instance_count" {
  description = "Nombre d'instances EC2 à créer"
  type        = number
  default     = 3
}

variable "instance_type" {
  description = "Type d'instance EC2"
  type        = string
  default     = "t2.micro"
}

variable "ami_id" {
  description = "AMI Ubuntu 22.04 LTS (us-east-1)"
  type        = string
  default     = "ami-0c7217cdde317cfec"
}

variable "project_name" {
  description = "Nom du projet, utilisé comme préfixe"
  type        = string
  default     = "fiack-tp3"
}
EOF

# ------------------------------------------------------------
# key.tf
# ------------------------------------------------------------
echo "==> key.tf"
cat > key.tf <<'EOF'
# Génère une paire de clés RSA localement
resource "tls_private_key" "ssh" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Enregistre la clé publique sur AWS
resource "aws_key_pair" "this" {
  key_name   = "${var.project_name}-key"
  public_key = tls_private_key.ssh.public_key_openssh
}

# Sauvegarde la clé privée localement pour qu'Ansible l'utilise
resource "local_sensitive_file" "private_key" {
  content         = tls_private_key.ssh.private_key_pem
  filename        = "${path.module}/ansible/id_rsa"
  file_permission = "0600"
}
EOF

# ------------------------------------------------------------
# sg.tf
# ------------------------------------------------------------
echo "==> sg.tf"
cat > sg.tf <<'EOF'
resource "aws_security_group" "web" {
  name        = "${var.project_name}-sg"
  description = "Autorise SSH et HTTP"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg"
  }
}
EOF

# ------------------------------------------------------------
# ec2.tf
# ------------------------------------------------------------
echo "==> ec2.tf"
cat > ec2.tf <<'EOF'
resource "aws_instance" "web" {
  count                  = var.instance_count
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.this.key_name
  vpc_security_group_ids = [aws_security_group.web.id]

  tags = {
    Name = "${var.project_name}-web-${count.index + 1}"
  }
}
EOF

# ------------------------------------------------------------
# ansible.tf
# ------------------------------------------------------------
echo "==> ansible.tf"
cat > ansible.tf <<'EOF'
# Génère l'inventaire Ansible à partir des IPs publiques des instances
resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/ansible/inventory.tmpl", {
    instances = aws_instance.web
    ssh_key   = "${path.module}/ansible/id_rsa"
  })
  filename        = "${path.module}/ansible/inventory.ini"
  file_permission = "0644"
}
EOF

# ------------------------------------------------------------
# outputs.tf
# ------------------------------------------------------------
echo "==> outputs.tf"
cat > outputs.tf <<'EOF'
output "instance_public_ips" {
  description = "IPs publiques des instances EC2"
  value       = aws_instance.web[*].public_ip
}

output "instance_ids" {
  description = "IDs des instances"
  value       = aws_instance.web[*].id
}

output "ansible_command" {
  description = "Commande Ansible à lancer"
  value       = "cd ansible && ansible-playbook -i inventory.ini playbook.yml"
}
EOF

# ------------------------------------------------------------
# ansible/inventory.tmpl
# ------------------------------------------------------------
echo "==> ansible/inventory.tmpl"
cat > ansible/inventory.tmpl <<'EOF'
[web]
%{ for idx, instance in instances ~}
web-${idx + 1} ansible_host=${instance.public_ip}
%{ endfor ~}

[web:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=${ssh_key}
ansible_ssh_common_args='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null'
ansible_python_interpreter=/usr/bin/python3
EOF

# ------------------------------------------------------------
# ansible/playbook.yml
# ------------------------------------------------------------
echo "==> ansible/playbook.yml"
cat > ansible/playbook.yml <<'EOF'
---
- name: Installer et lancer Nginx sur toutes les instances
  hosts: web
  become: true
  gather_facts: true

  pre_tasks:
    - name: Attendre que les instances soient joignables
      ansible.builtin.wait_for_connection:
        delay: 5
        timeout: 120

  tasks:
    - name: Mettre à jour le cache APT
      ansible.builtin.apt:
        update_cache: true
        cache_valid_time: 3600

    - name: Installer Nginx
      ansible.builtin.apt:
        name: nginx
        state: present

    - name: Démarrer et activer Nginx
      ansible.builtin.systemd:
        name: nginx
        state: started
        enabled: true

    - name: Déposer une page d'accueil personnalisée
      ansible.builtin.copy:
        dest: /var/www/html/index.html
        content: |
          <!DOCTYPE html>
          <html>
            <head><title>{{ inventory_hostname }}</title></head>
            <body>
              <h1>Hello depuis {{ inventory_hostname }}</h1>
              <p>IP publique : {{ ansible_host }}</p>
            </body>
          </html>
        mode: '0644'

    - name: Vérifier que Nginx répond sur le port 80
      ansible.builtin.uri:
        url: http://127.0.0.1
        status_code: 200
      register: nginx_check

    - name: Afficher le statut
      ansible.builtin.debug:
        msg: "Nginx OK sur {{ inventory_hostname }} ({{ ansible_host }})"
EOF

# ------------------------------------------------------------
# .gitignore
# ------------------------------------------------------------
echo "==> .gitignore"
cat > .gitignore <<'EOF'
.terraform/
*.tfstate
*.tfstate.backup
.terraform.lock.hcl
crash.log
*.tfvars

# Secrets / clés générées
ansible/id_rsa
ansible/id_rsa.pub
ansible/inventory.ini
EOF

# ------------------------------------------------------------
# Fin
# ------------------------------------------------------------
echo ""
echo "=========================================="
echo "  Structure créée dans ./$PROJECT_DIR/"
echo "=========================================="
echo ""
echo "Arborescence :"
ls -la
echo ""
echo "ansible/ :"
ls -la ansible/
echo ""
echo "Étapes suivantes :"
echo "  cd $PROJECT_DIR"
echo "  terraform init"
echo "  terraform apply -auto-approve"
echo "  cd ansible && ansible-playbook -i inventory.ini playbook.yml"
