# Compute Infrastructure for Payment Service
# Application Load Balancer, Auto Scaling Group, Launch Template

# Application Load Balancer
resource "aws_lb" "tf-payment-service-staging-alb" {
  name               = "tf-payment-staging-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.tf-payment-service-staging-alb-sg.id]
  subnets            = aws_subnet.tf-payment-service-staging-public-subnet[*].id

  enable_deletion_protection = false
  enable_http2              = true
  enable_cross_zone_load_balancing = true

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-alb"
    }
  )
}

# Target Group
resource "aws_lb_target_group" "tf-payment-service-staging-tg" {
  name     = "tf-payment-staging-tg"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = aws_vpc.tf-payment-service-staging-vpc.id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    path                = "/health"
    matcher             = "200"
  }

  deregistration_delay = 30

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-tg"
    }
  )
}

# ALB Listener - HTTP
resource "aws_lb_listener" "tf-payment-service-staging-http" {
  load_balancer_arn = aws_lb.tf-payment-service-staging-alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tf-payment-service-staging-tg.arn
  }
}

# Launch Template
resource "aws_launch_template" "tf-payment-service-staging-lt" {
  name_prefix   = "tf-payment-staging-"
  image_id      = var.ami_id
  instance_type = var.instance_type

  vpc_security_group_ids = [aws_security_group.tf-payment-service-staging-app-sg.id]

  iam_instance_profile {
    name = aws_iam_instance_profile.tf-payment-service-staging-profile.name
  }

  user_data = base64encode(templatefile("${path.module}/user-data.sh", {
    environment = local.environment
    app_name    = local.app_name
  }))

  monitoring {
    enabled = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(
      local.common_tags,
      {
        Name = "tf-payment-service-staging-instance"
      }
    )
  }
}

# Auto Scaling Group
resource "aws_autoscaling_group" "tf-payment-service-staging-asg" {
  name                = "tf-payment-service-staging-asg"
  vpc_zone_identifier = aws_subnet.tf-payment-service-staging-private-subnet[*].id
  target_group_arns   = [aws_lb_target_group.tf-payment-service-staging-tg.arn]
  
  min_size         = var.asg_min_size
  max_size         = var.asg_max_size
  desired_capacity = var.asg_desired_capacity

  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.tf-payment-service-staging-lt.id
    version = "$Latest"
  }

  enabled_metrics = [
    "GroupDesiredCapacity",
    "GroupInServiceInstances",
    "GroupMinSize",
    "GroupMaxSize",
    "GroupTotalInstances"
  ]

  tag {
    key                 = "Name"
    value               = "tf-payment-service-staging-asg"
    propagate_at_launch = true
  }

  dynamic "tag" {
    for_each = local.common_tags
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }
}

# Auto Scaling Policy - CPU Based
resource "aws_autoscaling_policy" "tf-payment-service-staging-cpu-policy" {
  name                   = "tf-payment-staging-cpu-policy"
  autoscaling_group_name = aws_autoscaling_group.tf-payment-service-staging-asg.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 70.0
  }
}

# IAM Role for EC2 Instances
resource "aws_iam_role" "tf-payment-service-staging-role" {
  name = "tf-payment-service-staging-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

# IAM Instance Profile
resource "aws_iam_instance_profile" "tf-payment-service-staging-profile" {
  name = "tf-payment-service-staging-profile"
  role = aws_iam_role.tf-payment-service-staging-role.name

  tags = local.common_tags
}

# Attach CloudWatch Logs Policy
resource "aws_iam_role_policy_attachment" "tf-payment-service-staging-cloudwatch" {
  role       = aws_iam_role.tf-payment-service-staging-role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}
