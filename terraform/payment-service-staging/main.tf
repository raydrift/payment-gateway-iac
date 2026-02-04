# Terraform Configuration for Payment Service - Staging Environment
# Application: payment-service
# Environment: staging
# Criticality: P0
# Compliance: SOC2
# Generated: February 3, 2026

terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  
  backend "s3" {
    bucket         = "tf-state-payment-gateway"
    key            = "payment-service/staging/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "tf-state-lock"
  }
}

provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = {
      Application = "payment-service"
      Environment = "staging"
      ManagedBy   = "terraform"
      Criticality = "P0"
      Compliance  = "SOC2"
      Owner       = "Michele Williams"
    }
  }
}

# Local variables
locals {
  app_name    = "payment-service"
  environment = "staging"
  region      = "us-east-1"
  
  common_tags = {
    Application = local.app_name
    Environment = local.environment
    Terraform   = "true"
  }
}
