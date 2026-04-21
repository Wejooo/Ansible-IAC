# Inventaire Ansible avec 2 groupes et les infos de connexion DB
resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/ansible/inventory.tmpl", {
    appserver_ip                     = aws_instance.appserver.public_ip
    dbserver_ip                      = aws_instance.dbserver.public_ip
    dbserver_private_ip              = aws_instance.dbserver.private_ip
    ssh_key                          = abspath("${path.module}/ansible/id_rsa")
    mysql_password                   = var.mysql_password
    semaphore_admin_password         = var.semaphore_admin_password
    semaphore_access_key_encryption  = var.semaphore_access_key_encryption
  })
  filename        = "${path.module}/ansible/inventory.ini"
  file_permission = "0644"
}
