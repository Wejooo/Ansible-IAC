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
