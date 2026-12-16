output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.vehicle_ec2.id
}

output "public_ip" {
  description = "EC2 public IP address"
  value       = aws_instance.vehicle_ec2.public_ip
}

output "application_url" {
  description = "Vehicle Assistance application URL"
  value       = "http://${aws_instance.vehicle_ec2.public_ip}:8080"
}

output "security_group_id" {
  description = "Security Group ID"
  value       = aws_security_group.vehicle_sg.id
}
