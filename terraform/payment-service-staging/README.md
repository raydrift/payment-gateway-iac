# Payment Service - Staging Infrastructure

Terraform configuration for payment-service staging environment.

## Overview

**Application**: payment-service  
**Environment**: staging  
**Region**: us-east-1  
**Criticality**: P0  
**Compliance**: SOC2  
**Owner**: Michele Williams

## Architecture Components

### Networking
- **VPC**: Custom VPC with CIDR 10.0.0.0/16
- **Subnets**: 2 public + 2 private subnets across 2 AZs
- **NAT Gateway**: Single NAT for private subnet internet access
- **Security Groups**: Separate SGs for ALB, application, database, and Redis

### Compute
- **Load Balancer**: Application Load Balancer (ALB) with HTTP listener
- **Auto Scaling**: ASG with 2-6 instances, target tracking based on CPU
- **Instance Type**: t3.medium
- **Monitoring**: CloudWatch agent for logs and metrics

### Database
- **Engine**: PostgreSQL 15.4
- **Instance**: db.t3.medium
- **Storage**: 20GB GP3 (auto-scaling to 100GB)
- **Encryption**: At-rest encryption enabled
- **Backups**: 7-day retention
- **Multi-AZ**: Disabled for staging (cost optimization)

### Cache
- **Engine**: Redis 7.0
- **Node Type**: cache.t3.micro
- **Encryption**: At-rest and in-transit encryption enabled
- **Backups**: 5-day snapshot retention
- **Purpose**: Session management, API caching, rate limiting

### Monitoring
- **CloudWatch Alarms**:
  - High CPU (EC2, RDS, Redis)
  - Unhealthy targets
  - High latency
  - High memory (Redis)
- **Log Groups**: Application logs and access logs with 30-day retention

## Prerequisites

1. AWS CLI configured with appropriate credentials
2. Terraform >= 1.0
3. S3 bucket for state: `tf-state-payment-gateway`
4. DynamoDB table for state locking: `tf-state-lock`

## Usage

### Initialize Terraform
```bash
cd terraform/payment-service-staging
terraform init
```

### Plan Infrastructure
```bash
terraform plan -var="db_password=<secure-password>"
```

### Apply Infrastructure
```bash
terraform apply -var="db_password=<secure-password>"
```

### Destroy Infrastructure
```bash
terraform destroy -var="db_password=<secure-password>"
```

## Variables

Create a `terraform.tfvars` file:

```hcl
aws_region          = "us-east-1"
vpc_cidr            = "10.0.0.0/16"
instance_type       = "t3.medium"
asg_min_size        = 2
asg_max_size        = 6
asg_desired_capacity = 3
db_instance_class   = "db.t3.medium"
db_username         = "paymentadmin"
db_password         = "CHANGE_ME_SECURE_PASSWORD"
redis_node_type     = "cache.t3.micro"
```

## Outputs

After applying, retrieve outputs:

```bash
terraform output alb_dns_name      # Load balancer DNS
terraform output db_endpoint        # Database connection string
terraform output redis_endpoint     # Redis connection endpoint
```

## Security Considerations

- All data encrypted at rest (RDS, Redis)
- Encryption in transit (Redis)
- IMDSv2 required for EC2 instances
- Private subnets for application and data tier
- Security groups with least privilege
- CloudWatch logging enabled

## Cost Estimate (Monthly)

- EC2 (3 x t3.medium): ~$95
- ALB: ~$25
- NAT Gateway: ~$35
- RDS (db.t3.medium): ~$70
- Redis (cache.t3.micro): ~$15
- CloudWatch: ~$10
- **Total**: ~$250/month

## Compliance

SOC2 requirements satisfied:
- ✅ Data encryption at rest and in transit
- ✅ Automated backups
- ✅ CloudWatch monitoring and alerting
- ✅ IAM roles with least privilege
- ✅ VPC isolation

## Support

**Owner**: Michele Williams  
**Team**: Payment Gateway Team  
**Slack**: #team-payment-gateway
