# Redis Cache Infrastructure for Payment Service
# ElastiCache Redis Cluster with encryption and backup

# ElastiCache Subnet Group
resource "aws_elasticache_subnet_group" "tf-payment-service-staging-redis-subnet" {
  name       = "tf-payment-service-staging-redis-subnet"
  subnet_ids = aws_subnet.tf-payment-service-staging-private-subnet[*].id

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-redis-subnet"
    }
  )
}

# Security Group for Redis
resource "aws_security_group" "tf-payment-service-staging-redis-sg" {
  name        = "tf-payment-service-staging-redis-sg"
  description = "Security group for payment-service Redis cache"
  vpc_id      = aws_vpc.tf-payment-service-staging-vpc.id

  ingress {
    description     = "Redis from application"
    from_port       = 6379
    to_port         = 6379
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
      Name = "tf-payment-service-staging-redis-sg"
    }
  )
}

# ElastiCache Redis Cluster
resource "aws_elasticache_cluster" "tf-payment-service-staging-redis" {
  cluster_id           = "tf-payment-staging-redis"
  engine               = "redis"
  engine_version       = "7.0"
  node_type            = var.redis_node_type
  num_cache_nodes      = 1
  parameter_group_name = "default.redis7"
  port                 = 6379
  subnet_group_name    = aws_elasticache_subnet_group.tf-payment-service-staging-redis-subnet.name
  security_group_ids   = [aws_security_group.tf-payment-service-staging-redis-sg.id]

  # Encryption
  at_rest_encryption_enabled = true
  transit_encryption_enabled = true

  # Maintenance
  maintenance_window       = "sun:05:00-sun:06:00"
  snapshot_window          = "03:00-04:00"
  snapshot_retention_limit = 5

  # High availability
  az_mode = "single-az"

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-redis"
    }
  )
}
