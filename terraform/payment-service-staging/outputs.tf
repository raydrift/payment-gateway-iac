# Outputs for Payment Service Staging Infrastructure

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.tf-payment-service-staging-vpc.id
}

output "alb_dns_name" {
  description = "DNS name of the load balancer"
  value       = aws_lb.tf-payment-service-staging-alb.dns_name
}

output "alb_arn" {
  description = "ARN of the load balancer"
  value       = aws_lb.tf-payment-service-staging-alb.arn
}

output "db_endpoint" {
  description = "Database endpoint"
  value       = aws_db_instance.tf-payment-service-staging-db.endpoint
  sensitive   = true
}

output "db_name" {
  description = "Database name"
  value       = aws_db_instance.tf-payment-service-staging-db.db_name
}

output "redis_endpoint" {
  description = "Redis cluster endpoint"
  value       = aws_elasticache_cluster.tf-payment-service-staging-redis.cache_nodes[0].address
  sensitive   = true
}

output "redis_port" {
  description = "Redis cluster port"
  value       = aws_elasticache_cluster.tf-payment-service-staging-redis.port
}

output "asg_name" {
  description = "Auto Scaling Group name"
  value       = aws_autoscaling_group.tf-payment-service-staging-asg.name
}

output "log_group_application" {
  description = "CloudWatch Log Group for application logs"
  value       = aws_cloudwatch_log_group.tf-payment-service-staging-app-logs.name
}

output "log_group_access" {
  description = "CloudWatch Log Group for access logs"
  value       = aws_cloudwatch_log_group.tf-payment-service-staging-access-logs.name
}
