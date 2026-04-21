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
