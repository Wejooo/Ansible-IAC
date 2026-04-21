#!/bin/bash
# ============================================================
# Script de génération du TP3 - Exercice 3
# Terraform + Ansible + Docker (Nginx + MySQL)
# Usage : bash setup-exo3.sh
# ============================================================

set -e

PROJECT_DIR="FIACK-TP3-EXO3"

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
  default     = "fiack-exo3"
}

variable "mysql_root_password" {
  description = "Mot de passe root MySQL"
  type        = string
  default     = "ChangeMe123!"
  sensitive   = true
}
EOF

# ------------------------------------------------------------
# key.tf
# ------------------------------------------------------------
echo "==> key.tf"
cat > key.tf <<'EOF'
resource "tls_private_key" "ssh" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "this" {
  key_name   = "${var.project_name}-key"
  public_key = tls_private_key.ssh.public_key_openssh
}

resource "local_sensitive_file" "private_key" {
  content         = tls_private_key.ssh.private_key_pem
  filename        = "${path.module}/ansible/id_rsa"
  file_permission = "0600"
}
EOF

# ------------------------------------------------------------
# sg.tf (un SG par rôle)
# ------------------------------------------------------------
echo "==> sg.tf"
cat > sg.tf <<'EOF'
# SG pour le webserver : SSH + HTTP
resource "aws_security_group" "web" {
  name        = "${var.project_name}-web-sg"
  description = "Webserver - SSH et HTTP"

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
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-web-sg"
  }
}

# SG pour le dbserver : SSH + MySQL
resource "aws_security_group" "db" {
  name        = "${var.project_name}-db-sg"
  description = "DBserver - SSH et MySQL"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "MySQL"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-db-sg"
  }
}
EOF

# ------------------------------------------------------------
# ec2.tf
# ------------------------------------------------------------
echo "==> ec2.tf"
cat > ec2.tf <<'EOF'
resource "aws_instance" "webserver" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.this.key_name
  vpc_security_group_ids = [aws_security_group.web.id]

  tags = {
    Name = "${var.project_name}-webserver"
    Role = "web"
  }
}

resource "aws_instance" "dbserver" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.this.key_name
  vpc_security_group_ids = [aws_security_group.db.id]

  tags = {
    Name = "${var.project_name}-dbserver"
    Role = "db"
  }
}
EOF

# ------------------------------------------------------------
# ansible.tf
# ------------------------------------------------------------
echo "==> ansible.tf"
cat > ansible.tf <<'EOF'
# Inventaire avec deux groupes : webserver et dbserver
resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/ansible/inventory.tmpl", {
    webserver_ip        = aws_instance.webserver.public_ip
    dbserver_ip         = aws_instance.dbserver.public_ip
    ssh_key             = abspath("${path.module}/ansible/id_rsa")
    mysql_root_password = var.mysql_root_password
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
output "webserver_ip" {
  description = "IP publique du webserver"
  value       = aws_instance.webserver.public_ip
}

output "dbserver_ip" {
  description = "IP publique du dbserver"
  value       = aws_instance.dbserver.public_ip
}

output "ansible_command" {
  description = "Commande pour lancer le playbook"
  value       = "cd ansible && ansible-playbook -i inventory.ini playbook.yml"
}

output "check_nginx" {
  description = "Commande pour tester Nginx"
  value       = "curl http://${aws_instance.webserver.public_ip}"
}

output "check_mysql" {
  description = "Commande pour tester MySQL"
  value       = "mysql -h ${aws_instance.dbserver.public_ip} -u root -p"
}
EOF

# ------------------------------------------------------------
# ansible/inventory.tmpl
# ------------------------------------------------------------
echo "==> ansible/inventory.tmpl"
cat > ansible/inventory.tmpl <<'EOF'
[webserver]
webserver ansible_host=${webserver_ip}

[dbserver]
dbserver ansible_host=${dbserver_ip} mysql_root_password=${mysql_root_password}

[all:vars]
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
# ============================================================
# PLAY 1 - Installation de Docker sur TOUTES les instances
# ============================================================
- name: Installer Docker sur toutes les instances
  hosts: all
  become: true
  gather_facts: true

  pre_tasks:
    - name: Attendre que les instances soient joignables
      ansible.builtin.wait_for_connection:
        delay: 5
        timeout: 180

  tasks:
    - name: Mettre à jour le cache APT
      ansible.builtin.apt:
        update_cache: true
        cache_valid_time: 3600

    - name: Installer les pré-requis
      ansible.builtin.apt:
        name:
          - ca-certificates
          - curl
          - gnupg
          - python3-pip
        state: present

    - name: Créer le répertoire keyrings
      ansible.builtin.file:
        path: /etc/apt/keyrings
        state: directory
        mode: '0755'

    - name: Télécharger la clé GPG Docker
      ansible.builtin.get_url:
        url: https://download.docker.com/linux/ubuntu/gpg
        dest: /etc/apt/keyrings/docker.asc
        mode: '0644'
        force: true

    - name: Ajouter le dépôt Docker
      ansible.builtin.apt_repository:
        repo: "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu {{ ansible_distribution_release }} stable"
        state: present
        filename: docker

    - name: Installer Docker Engine
      ansible.builtin.apt:
        name:
          - docker-ce
          - docker-ce-cli
          - containerd.io
        state: present
        update_cache: true

    - name: Démarrer et activer Docker
      ansible.builtin.systemd:
        name: docker
        state: started
        enabled: true

    - name: Installer le module Python docker (pour Ansible)
      ansible.builtin.pip:
        name: docker
        state: present
        break_system_packages: true

# ============================================================
# PLAY 2 - Nginx en container sur le WEBSERVER
# ============================================================
- name: Déployer Nginx (Docker) sur le webserver
  hosts: webserver
  become: true

  tasks:
    - name: Pull de l'image nginx
      community.docker.docker_image:
        name: nginx
        source: pull

    - name: Lancer le container nginx sur le port 80
      community.docker.docker_container:
        name: nginx
        image: nginx
        state: started
        restart_policy: always
        ports:
          - "80:80"

    - name: Vérifier que Nginx répond sur le port 80
      ansible.builtin.uri:
        url: http://127.0.0.1
        status_code: 200
      register: nginx_check
      retries: 5
      delay: 3
      until: nginx_check.status == 200

    - name: Afficher le statut Nginx
      ansible.builtin.debug:
        msg: "Nginx OK sur {{ inventory_hostname }} ({{ ansible_host }})"

# ============================================================
# PLAY 3 - MySQL en container sur le DBSERVER
# ============================================================
- name: Déployer MySQL (Docker) sur le dbserver
  hosts: dbserver
  become: true

  tasks:
    - name: Pull de l'image mysql
      community.docker.docker_image:
        name: "mysql:8.0"
        source: pull

    - name: Lancer le container mysql sur le port 3306
      community.docker.docker_container:
        name: mysql
        image: "mysql:8.0"
        state: started
        restart_policy: always
        ports:
          - "3306:3306"
        env:
          MYSQL_ROOT_PASSWORD: "{{ mysql_root_password }}"
          MYSQL_DATABASE: "appdb"
        volumes:
          - mysql_data:/var/lib/mysql

    - name: Attendre que MySQL soit prêt (max 60s)
      ansible.builtin.wait_for:
        host: 127.0.0.1
        port: 3306
        timeout: 60

    - name: Vérifier que MySQL répond
      ansible.builtin.command: >
        docker exec mysql mysqladmin ping -h localhost
        -u root -p{{ mysql_root_password }}
      register: mysql_check
      changed_when: false
      retries: 10
      delay: 3
      until: mysql_check.rc == 0

    - name: Afficher le statut MySQL
      ansible.builtin.debug:
        msg: "MySQL OK sur {{ inventory_hostname }} ({{ ansible_host }})"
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

ansible/id_rsa
ansible/id_rsa.pub
ansible/inventory.ini
EOF

# ------------------------------------------------------------
# README
# ------------------------------------------------------------
echo "==> README.md"
cat > README.md <<'EOF'
# TP3 - Exercice 3 : AWS + Docker (Nginx + MySQL)

## Architecture

- **webserver** (EC2) : Nginx dans un container Docker (port 80)
- **dbserver**  (EC2) : MySQL 8 dans un container Docker (port 3306)

## Pré-requis

```bash
# AWS CLI configuré
aws configure

# Ansible + collection docker
apt install -y ansible
ansible-galaxy collection install community.docker
```

## Déploiement

```bash
terraform init
terraform apply -auto-approve

cd ansible
ansible-playbook -i inventory.ini playbook.yml
```

## Vérifications

```bash
# Nginx
terraform output -raw webserver_ip
curl http://<webserver_ip>

# MySQL (depuis ta machine, nécessite mysql-client)
terraform output -raw dbserver_ip
mysql -h <dbserver_ip> -u root -p
# mot de passe par défaut : ChangeMe123!

# Ou en SSH sur le dbserver :
ssh -i ansible/id_rsa ubuntu@<dbserver_ip>
sudo docker ps
sudo docker exec -it mysql mysql -u root -p
```

## Nettoyage

```bash
terraform destroy -auto-approve
```
EOF

# ------------------------------------------------------------
# Fin
# ------------------------------------------------------------
echo ""
echo "=========================================="
echo "  Structure créée dans ./$PROJECT_DIR/"
echo "=========================================="
echo ""
ls -la
echo ""
echo "ansible/ :"
ls -la ansible/
echo ""
echo "Étapes suivantes :"
echo "  cd $PROJECT_DIR"
echo "  ansible-galaxy collection install community.docker"
echo "  terraform init"
echo "  terraform apply -auto-approve"
echo "  cd ansible && ansible-playbook -i inventory.ini playbook.yml"
