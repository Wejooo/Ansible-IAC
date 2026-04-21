# Génère l'inventaire Ansible à partir des IPs publiques des instances
resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/ansible/inventory.tmpl", {
    instances = aws_instance.web
    ssh_key   = "${path.module}/ansible/id_rsa"
  })
  filename        = "${path.module}/ansible/inventory.ini"
  file_permission = "0644"
}
