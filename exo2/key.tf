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
