# # Data source
# data "aws_availability_zones" "available"{
#   state = "available"
# }

# #VPC (Virtual Private Cloud)
# resource "aws_vpc" "devops"{
#   cidr_block = var.vpc_cidr
#   enable_dns_support = true
#   enable_dns_hostnames = true
#   tags{
#      Name = "${var.project_name}-vpc"
#   }

# }

# # Internet Gateway
# resource "aws_internet_gateway" "devops"{ 
#   vpc_id = aws_vpc.devops.id
#   tags{
#     Name = "${var.project_name}-igw"
#   }
# }

# #Public Subnets
# resource "aws_subnet" "public_A"{
#   vpc_id = aws_vpc.devops.id 
#   cidr_block = var.public_subnet_A_cidr
#   availability_zone = data.aws_availability_zones.available.names[0]
#   map_public_ip_on_launch = true
#   tags = {
#     Name = "${var.project_name}-public-a"
#     Tier = "public"
#   }
# }

# # Public Subnet B
# resource "aws_subnet" "public_B"{
#   vpc_id = aws_vpc.devops.id
#   cidr_block = var.public_subnet_B_cidr
#   availability_zone = data.aws_availability_zones.available.names[1]
#   map_public_ip_on_launch = true
#   tags ={
#      Name = "${var.project_name}-public-b"
#      Tier = "public"
#   }
# }


# # Public Route Table
# resource "aws_route_table" "public" {
#   vpc_id = aws_vpc.devops.id

#   route {
#     cidr_block = "0.0.0.0/0"
#     gateway_id = aws_internet_gateway.devops.id
#   }

#   tags = {
#     Name = "${var.project_name}-public-rt"
#   }
# }

# # Route Table connect to Subnet A
# resource "aws_route_table_association" "public_A"{
#   subnet_id = aws_subnet.public_A.id
#   route_table_id = aws_route_table.public.id
# }

# # Route Table connect to Subnet B
# resource "aws_route_table_association" "public_B"{
#   subnet_id = aws_subnet.public_B.id
#   route_table_id = aws_route_table.public.id
# }

# # Security Group for ALB
# resource "aws_security_group" "alb"{
#   name = "${var.project_name}-alb-sg"
#   description = "Allow public HTTP and HTTPS traffic to the Application Load Balancer"
#   vpc_id      = aws_vpc.devops.id
# }



# data "aws_availability_zones" "available" {
#   state = "available"
# }

# variable "availability_zones" {
#   type = list(string)

#   default = [
#     "ap-southeast-1a",
#     "ap-southeast-1b"
#   ]
# }

# -------------------------
# VPC and Internet Gateway
# -------------------------
resource "aws_vpc" "devops" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

resource "aws_internet_gateway" "devops" {
  vpc_id = aws_vpc.devops.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# -------------------------
# Public subnets
# Two AZs are required by an AWS Application Load Balancer.
# -------------------------
resource "aws_subnet" "public_a" {
  vpc_id     = aws_vpc.devops.id
  cidr_block = var.public_subnet_a_cidr
  # availability_zone       = data.aws_availability_zones.available.names[0]
  availability_zone       = var.availability_zones[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-a"
    Tier = "public"
  }
}

resource "aws_subnet" "public_b" {
  vpc_id     = aws_vpc.devops.id
  cidr_block = var.public_subnet_b_cidr
  # availability_zone       = data.aws_availability_zones.available.names[1]
  availability_zone       = var.availability_zones[1]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-b"
    Tier = "public"
  }
}

# -------------------------
# Public routing
# -------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.devops.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.devops.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

resource "aws_route_table_association" "public_a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_b" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

# -------------------------
# Security Group: ALB
# -------------------------
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Allow public HTTP and HTTPS traffic to the Application Load Balancer"
  vpc_id      = aws_vpc.devops.id

  ingress {
    description = "HTTP from the Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS from the Internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-alb-sg"
  }
}

# -------------------------
# Security Group: Jenkins EC2
# -------------------------
resource "aws_security_group" "jenkins" {
  name        = "${var.project_name}-jenkins-sg"
  description = "Access rules for the Jenkins server"
  vpc_id      = aws_vpc.devops.id

  ingress {
    description = "SSH from the administrator IP range"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  ingress {
    description = "Jenkins UI from the administrator IP range"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-jenkins-sg"
  }
}

# -------------------------
# Security Group: Worker EC2s
# Machine 2: SonarQube
# Machine 3: Nexus Repository
# -------------------------
resource "aws_security_group" "workers" {
  name        = "${var.project_name}-workers-sg"
  description = "Access rules for SonarQube and Nexus worker servers"
  vpc_id      = aws_vpc.devops.id

  ingress {
    description = "SSH from the administrator IP range"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  ingress {
    description     = "SSH from Jenkins for future Ansible tasks"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins.id]
  }

  ingress {
    description     = "SonarQube from the ALB"
    from_port       = 9000
    to_port         = 9000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  ingress {
    description     = "Nexus Repository from the ALB"
    from_port       = 8081
    to_port         = 8081
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-workers-sg"
  }
}
