variable "ami_id" {
  description = "Ubuntu EC2 AMI ID"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "key_name" {
  description = "Existing AWS EC2 key pair"
  type        = string
}

variable "ssh_cidr" {
  description = "Your public IP for SSH access"
  type        = string
}
