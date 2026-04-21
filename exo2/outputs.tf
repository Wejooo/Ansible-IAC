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
