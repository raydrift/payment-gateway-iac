# Database Infrastructure for Payment Service
# RDS PostgreSQL with encryption and automated backups

# DB Subnet Group
resource "aws_db_subnet_group" "tf-payment-service-staging-db-subnet" {
  name       = "tf-payment-service-staging-db-subnet"
  subnet_ids = aws_subnet.tf-payment-service-staging-private-subnet[*].id

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-db-subnet"
    }
  )
}

# Security Group for RDS
resource "aws_security_group" "tf-payment-service-staging-db-sg" {
  name        = "tf-payment-service-staging-db-sg"
  description = "Security group for payment-service database"
  vpc_id      = aws_vpc.tf-payment-service-staging-vpc.id

  ingress {
    description     = "PostgreSQL from application"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.tf-payment-service-staging-app-sg.id]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-db-sg"
    }
  )
}

# RDS PostgreSQL Instance
resource "aws_db_instance" "tf-payment-service-staging-db" {
  identifier     = "tf-payment-staging-db"
  engine         = "postgres"
  engine_version = "15.4"
  instance_class = var.db_instance_class

  allocated_storage     = 20
  max_allocated_storage = 100
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = "payment_service"
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.tf-payment-service-staging-db-subnet.name
  vpc_security_group_ids = [aws_security_group.tf-payment-service-staging-db-sg.id]

  # Backup configuration
  backup_retention_period = 7
  backup_window           = "03:00-04:00"
  maintenance_window      = "sun:04:00-sun:05:00"

  # Monitoring
  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]
  monitoring_interval             = 60
  monitoring_role_arn             = aws_iam_role.tf-payment-service-staging-rds-monitoring.arn

  # Performance Insights
  performance_insights_enabled = true

  # Deletion protection
  deletion_protection = false
  skip_final_snapshot = true

  # Multi-AZ for staging (can be disabled for cost savings)
  multi_az = false

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-db"
    }
  )
}

# IAM Role for RDS Enhanced Monitoring
resource "aws_iam_role" "tf-payment-service-staging-rds-monitoring" {
  name = "tf-payment-service-staging-rds-monitoring"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

# Attach RDS Enhanced Monitoring Policy
resource "aws_iam_role_policy_attachment" "tf-payment-service-staging-rds-monitoring" {
  role       = aws_iam_role.tf-payment-service-staging-rds-monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}
