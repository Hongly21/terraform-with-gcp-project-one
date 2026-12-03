# output "vpc_id" {
#   description = "ID of the project VPC"
#   value       = aws_vpc.devops.id
# }

# output "public_subnet_ids" {
#   description = "IDs of the two public subnets"
#   value = [
#     aws_subnet.public_a.id,
#     aws_subnet.public_b.id
#   ]
# }

# output "availability_zones" {
#   description = "Availability Zones used by the public subnets"
#   value = [
#     aws_subnet.public_a.availability_zone,
#     aws_subnet.public_b.availability_zone
#   ]
# }

# output "alb_security_group_id" {
#   description = "Security group ID for the future Application Load Balancer"
#   value       = aws_security_group.alb.id
# }

# output "jenkins_security_group_id" {
#   description = "Security group ID for the future Jenkins EC2 instance"
#   value       = aws_security_group.jenkins.id
# }

# output "workers_security_group_id" {
#   description = "Security group ID for the future SonarQube and Nexus EC2 instances"
#   value       = aws_security_group.workers.id
# }






output "vpc_id" {
  description = "ID of the project VPC"
  value       = aws_vpc.devops.id
}

output "public_subnet_ids" {
  description = "IDs of the two public subnets"
  value = [
    aws_subnet.public_a.id,
    aws_subnet.public_b.id
  ]
}

output "availability_zones" {
  description = "Availability Zones used by the public subnets"
  value = [
    aws_subnet.public_a.availability_zone,
    aws_subnet.public_b.availability_zone
  ]
}

output "alb_security_group_id" {
  description = "Security group ID for the future Application Load Balancer"
  value       = aws_security_group.alb.id
}

output "jenkins_security_group_id" {
  description = "Security group ID for the future Jenkins EC2 instance"
  value       = aws_security_group.jenkins.id
}

output "workers_security_group_id" {
  description = "Security group ID for the future SonarQube and Nexus EC2 instances"
  value       = aws_security_group.workers.id
}

output "machine1_id" {
  description = "Machine 1 EC2 instance ID"
  value       = aws_instance.machine1.id
}

output "machine1_public_ip" {
  description = "Machine 1 public IPv4 address"
  value       = aws_instance.machine1.public_ip
}

output "machine1_private_ip" {
  description = "Machine 1 private IPv4 address"
  value       = aws_instance.machine1.private_ip
}

output "machine2_id" {
  description = "Machine 2 EC2 instance ID"
  value       = aws_instance.machine2.id
}

output "machine2_public_ip" {
  description = "Machine 2 public IPv4 address"
  value       = aws_instance.machine2.public_ip
}

output "machine2_private_ip" {
  description = "Machine 2 private IPv4 address"
  value       = aws_instance.machine2.private_ip
}

output "machine3_id" {
  description = "Machine 3 EC2 instance ID"
  value       = aws_instance.machine3.id
}

output "machine3_public_ip" {
  description = "Machine 3 public IPv4 address"
  value       = aws_instance.machine3.public_ip
}

output "machine3_private_ip" {
  description = "Machine 3 private IPv4 address"
  value       = aws_instance.machine3.private_ip
}

output "ssh_commands" {
  description = "SSH commands for the three machines"
  value = {
    machine1 = "ssh -i <PATH_TO_PRIVATE_KEY> ubuntu@${aws_instance.machine1.public_ip}"
    machine2 = "ssh -i <PATH_TO_PRIVATE_KEY> ubuntu@${aws_instance.machine2.public_ip}"
    machine3 = "ssh -i <PATH_TO_PRIVATE_KEY> ubuntu@${aws_instance.machine3.public_ip}"
  }
}


output "alb_dns_name" {
  description = "Public DNS name of the Application Load Balancer"
  value       = aws_lb.devops.dns_name
}

output "sonarqube_target_group_arn" {
  description = "SonarQube target group ARN"
  value       = aws_lb_target_group.sonarqube.arn
}


output "nexus_target_group_arn" {
  description = "Nexus target group ARN"
  value       = aws_lb_target_group.nexus.arn
}


output "sonarqube_alb_url" {
  description = "HTTP URL using the configured SonarQube hostname"
  value       = "http://${var.sonarqube_host}"
}


output "nexus_alb_url" {
  description = "HTTP URL using the configured Nexus hostname"
  value       = "http://${var.nexus_host}"
}