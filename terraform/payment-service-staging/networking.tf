# Networking Infrastructure for Payment Service
# VPC, Subnets, Security Groups, NAT Gateway

# VPC
resource "aws_vpc" "tf-payment-service-staging-vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-vpc"
    }
  )
}

# Internet Gateway
resource "aws_internet_gateway" "tf-payment-service-staging-igw" {
  vpc_id = aws_vpc.tf-payment-service-staging-vpc.id

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-igw"
    }
  )
}

# Public Subnets (2 AZs for HA)
resource "aws_subnet" "tf-payment-service-staging-public-subnet" {
  count             = 2
  vpc_id            = aws_vpc.tf-payment-service-staging-vpc.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone = data.aws_availability_zones.available.names[count.index]
  
  map_public_ip_on_launch = true

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-public-subnet-${count.index + 1}"
      Type = "public"
    }
  )
}

# Private Subnets (2 AZs for HA)
resource "aws_subnet" "tf-payment-service-staging-private-subnet" {
  count             = 2
  vpc_id            = aws_vpc.tf-payment-service-staging-vpc.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 10)
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-private-subnet-${count.index + 1}"
      Type = "private"
    }
  )
}

# Elastic IP for NAT Gateway
resource "aws_eip" "tf-payment-service-staging-nat-eip" {
  domain = "vpc"

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-nat-eip"
    }
  )
}

# NAT Gateway
resource "aws_nat_gateway" "tf-payment-service-staging-nat" {
  allocation_id = aws_eip.tf-payment-service-staging-nat-eip.id
  subnet_id     = aws_subnet.tf-payment-service-staging-public-subnet[0].id

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-nat"
    }
  )
}

# Public Route Table
resource "aws_route_table" "tf-payment-service-staging-public-rt" {
  vpc_id = aws_vpc.tf-payment-service-staging-vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.tf-payment-service-staging-igw.id
  }

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-public-rt"
    }
  )
}

# Private Route Table
resource "aws_route_table" "tf-payment-service-staging-private-rt" {
  vpc_id = aws_vpc.tf-payment-service-staging-vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.tf-payment-service-staging-nat.id
  }

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-private-rt"
    }
  )
}

# Route Table Associations - Public
resource "aws_route_table_association" "tf-payment-service-staging-public-rta" {
  count          = 2
  subnet_id      = aws_subnet.tf-payment-service-staging-public-subnet[count.index].id
  route_table_id = aws_route_table.tf-payment-service-staging-public-rt.id
}

# Route Table Associations - Private
resource "aws_route_table_association" "tf-payment-service-staging-private-rta" {
  count          = 2
  subnet_id      = aws_subnet.tf-payment-service-staging-private-subnet[count.index].id
  route_table_id = aws_route_table.tf-payment-service-staging-private-rt.id
}

# Security Group for Application Load Balancer
resource "aws_security_group" "tf-payment-service-staging-alb-sg" {
  name        = "tf-payment-service-staging-alb-sg"
  description = "Security group for payment-service ALB"
  vpc_id      = aws_vpc.tf-payment-service-staging-vpc.id

  ingress {
    description = "HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-alb-sg"
    }
  )
}

# Security Group for Application
resource "aws_security_group" "tf-payment-service-staging-app-sg" {
  name        = "tf-payment-service-staging-app-sg"
  description = "Security group for payment-service application"
  vpc_id      = aws_vpc.tf-payment-service-staging-vpc.id

  ingress {
    description     = "HTTP from ALB"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.tf-payment-service-staging-alb-sg.id]
  }

  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-app-sg"
    }
  )
}

# Data source for availability zones
data "aws_availability_zones" "available" {
  state = "available"
}
