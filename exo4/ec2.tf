resource "aws_instance" "appserver" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.this.key_name
  vpc_security_group_ids = [aws_security_group.app.id]

  root_block_device {
    volume_size = 20
  }

  tags = {
    Name = "${var.project_name}-appserver"
    Role = "semaphore"
  }
}

resource "aws_instance" "dbserver" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.this.key_name
  vpc_security_group_ids = [aws_security_group.db.id]

  tags = {
    Name = "${var.project_name}-dbserver"
    Role = "mysql"
  }
}
