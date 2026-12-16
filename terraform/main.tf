# Security Group
resource "aws_security_group" "vehicle_sg" {

  name        = "vehicle-assistance-sg"
  description = "Security group for Vehicle Assistance application"

  # SSH access
  ingress {
    description = "SSH access from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_cidr]
  }

  # Frontend access
  ingress {
    description = "Frontend access"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Outgoing traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "Vehicle-Assistance-SG"
  }
}

# EC2 Instance
resource "aws_instance" "vehicle_ec2" {

  ami           = var.ami_id
  instance_type = var.instance_type
  key_name      = var.key_name

  vpc_security_group_ids = [
    aws_security_group.vehicle_sg.id
  ]

  tags = {
    Name = "Vehicle-Assistance-EC2"
  }
}
