# variable "aws_region"{
#   description = "AWS region"
#   type = string
#   default ="ap-southeast-1"
# }



# variable "aws_region" {
#   description = "AWS region"
#   type        = string
#   default     = "ap-southeast-1"
# }

# variable "project_name" {
#   description = "Prefix used for AWS resource names"
#   type        = string
#   default     = "devops-mini"
# }

# variable "vpc_cidr" {
#   description = "CIDR block for the project VPC"
#   type        = string
#   default     = "10.0.0.0/16"
# }

# variable "public_subnet_a_cidr" {
#   description = "CIDR block for public subnet A"
#   type        = string
#   default     = "10.0.1.0/24"
# }

# variable "public_subnet_b_cidr" {
#   description = "CIDR block for public subnet B"
#   type        = string
#   default     = "10.0.2.0/24"
# }

# variable "admin_cidr" {
#   description = "Your public IP in CIDR notation, for example 203.0.113.10/32"
#   type        = string
# }


# variable "availability_zones" {
#   description = "Availability Zones for public subnets"
#   type        = list(string)

#   default = [
#     "ap-southeast-1a",
#     "ap-southeast-1b"
#   ]
# }






variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Prefix used for AWS resource names"
  type        = string
  default     = "devops-mini"
}

variable "vpc_cidr" {
  description = "CIDR block for the project VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_a_cidr" {
  description = "CIDR block for public subnet A"
  type        = string
  default     = "10.0.1.0/24"
}

variable "public_subnet_b_cidr" {
  description = "CIDR block for public subnet B"
  type        = string
  default     = "10.0.2.0/24"
}

variable "admin_cidr" {
  description = "Your public IP in CIDR notation, for example 203.0.113.10/32"
  type        = string
}

variable "key_name" {
  description = "Existing EC2 Key Pair name in the selected AWS region"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for all three machines"
  type        = string
  default     = "t3.medium"
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB"
  type        = number
  default     = 30
}
variable "sonarqube_host" {
  description = "Hostname routed by the ALB to the SonarQube target group"
  type        = string
  default     = "sonarqube.longbin.me"
}

variable "nexus_host" {
  description = "Hostname routed by the ALB to the Nexus target group"
  type        = string
  default     = "nexus.longbin.me"
}


variable "availability_zones" {
  description = "Availability Zones for public subnets"
  type        = list(string)

  default = [
    "ap-southeast-1a",
    "ap-southeast-1b"
  ]
}