# Monitoring Infrastructure for Payment Service
# CloudWatch Alarms, Dashboards, Log Groups

# CloudWatch Log Group for Application
resource "aws_cloudwatch_log_group" "tf-payment-service-staging-app-logs" {
  name              = "/aws/payment-service/staging/application"
  retention_in_days = 30

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-app-logs"
    }
  )
}

# CloudWatch Log Group for Access Logs
resource "aws_cloudwatch_log_group" "tf-payment-service-staging-access-logs" {
  name              = "/aws/payment-service/staging/access"
  retention_in_days = 30

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-access-logs"
    }
  )
}

# CloudWatch Alarm - High CPU
resource "aws_cloudwatch_metric_alarm" "tf-payment-service-staging-high-cpu" {
  alarm_name          = "tf-payment-staging-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "This metric monitors ec2 cpu utilization"
  treat_missing_data  = "notBreaching"

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.tf-payment-service-staging-asg.name
  }

  tags = local.common_tags
}

# CloudWatch Alarm - Target Unhealthy
resource "aws_cloudwatch_metric_alarm" "tf-payment-service-staging-unhealthy-targets" {
  alarm_name          = "tf-payment-staging-unhealthy-targets"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Average"
  threshold           = 0
  alarm_description   = "This metric monitors unhealthy target count"

  dimensions = {
    TargetGroup  = aws_lb_target_group.tf-payment-service-staging-tg.arn_suffix
    LoadBalancer = aws_lb.tf-payment-service-staging-alb.arn_suffix
  }

  tags = local.common_tags
}

# CloudWatch Alarm - High Response Time
resource "aws_cloudwatch_metric_alarm" "tf-payment-service-staging-high-latency" {
  alarm_name          = "tf-payment-staging-high-latency"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Average"
  threshold           = 2
  alarm_description   = "This metric monitors target response time"

  dimensions = {
    LoadBalancer = aws_lb.tf-payment-service-staging-alb.arn_suffix
  }

  tags = local.common_tags
}

# CloudWatch Alarm - Database CPU
resource "aws_cloudwatch_metric_alarm" "tf-payment-service-staging-db-cpu" {
  alarm_name          = "tf-payment-staging-db-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "This metric monitors RDS CPU utilization"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.tf-payment-service-staging-db.id
  }

  tags = local.common_tags
}

# CloudWatch Alarm - Redis CPU
resource "aws_cloudwatch_metric_alarm" "tf-payment-service-staging-redis-cpu" {
  alarm_name          = "tf-payment-staging-redis-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ElastiCache"
  period              = 300
  statistic           = "Average"
  threshold           = 75
  alarm_description   = "This metric monitors Redis CPU utilization"

  dimensions = {
    CacheClusterId = aws_elasticache_cluster.tf-payment-service-staging-redis.id
  }

  tags = local.common_tags
}

# CloudWatch Alarm - Redis Memory
resource "aws_cloudwatch_metric_alarm" "tf-payment-service-staging-redis-memory" {
  alarm_name          = "tf-payment-staging-redis-high-memory"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "DatabaseMemoryUsagePercentage"
  namespace           = "AWS/ElastiCache"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "This metric monitors Redis memory utilization"

  dimensions = {
    CacheClusterId = aws_elasticache_cluster.tf-payment-service-staging-redis.id
  }

  tags = local.common_tags
}
