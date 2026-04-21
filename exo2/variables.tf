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
