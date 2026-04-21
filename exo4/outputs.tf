output "appserver_ip" {
  description = "IP publique de l'appserver (Semaphore UI)"
  value       = aws_instance.appserver.public_ip
}

output "dbserver_ip" {
  description = "IP publique du dbserver (MySQL)"
  value       = aws_instance.dbserver.public_ip
}

output "semaphore_url" {
  description = "URL d'accès à Semaphore UI"
  value       = "http://${aws_instance.appserver.public_ip}:3000"
}

output "semaphore_login" {
  description = "Identifiants Semaphore"
  value       = "admin / ${var.semaphore_admin_password}"
  sensitive   = true
}

output "ansible_command" {
  description = "Commande pour lancer le playbook"
  value       = "cd ansible && ansible-playbook -i inventory.ini playbook.yml"
}
