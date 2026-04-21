variable "aws_region" {
  description = "Région AWS"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "Type d'instance EC2 (Semaphore a besoin d'un peu de RAM)"
  type        = string
  default     = "t3.small"
}

variable "ami_id" {
  description = "AMI Ubuntu 22.04 LTS (us-east-1)"
  type        = string
  default     = "ami-0c7217cdde317cfec"
}

variable "project_name" {
  description = "Nom du projet"
  type        = string
  default     = "fiack-exo4"
}

variable "mysql_password" {
  description = "Mot de passe MySQL pour l'utilisateur semaphore"
  type        = string
  default     = "semaphore_pwd_2026"
  sensitive   = true
}

variable "semaphore_admin_password" {
  description = "Mot de passe admin de Semaphore UI"
  type        = string
  default     = "Admin2026!"
  sensitive   = true
}

variable "semaphore_access_key_encryption" {
  description = "Clé de chiffrement (générer avec: head -c32 /dev/urandom | base64)"
  type        = string
  default     = "gs72mPntFATGJs9qK0pQ0rKtfidlexiMjYCH9gWKhTU="
}
