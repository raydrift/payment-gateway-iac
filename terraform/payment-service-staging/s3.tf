# S3 Bucket Infrastructure for Payment Service
# Purpose: Store order documents, receipts, invoices, transaction logs
# Encryption: Server-side encryption with KMS
# Access: Private with VPC endpoint

# Main S3 Bucket
resource "aws_s3_bucket" "tf-payment-service-staging-bucket" {
  bucket = "tf-payment-service-staging-${data.aws_caller_identity.current.account_id}"

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-bucket"
    }
  )
}

# Enable Versioning
resource "aws_s3_bucket_versioning" "tf-payment-service-staging-versioning" {
  bucket = aws_s3_bucket.tf-payment-service-staging-bucket.id

  versioning_configuration {
    status     = "Enabled"
    mfa_delete = "Disabled"
  }
}

# Server-Side Encryption (KMS)
resource "aws_s3_bucket_server_side_encryption_configuration" "tf-payment-service-staging-sse" {
  bucket = aws_s3_bucket.tf-payment-service-staging-bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.tf-payment-service-staging-s3-key.arn
    }
    bucket_key_enabled = true
  }
}

# Block Public Access
resource "aws_s3_bucket_public_access_block" "tf-payment-service-staging-pab" {
  bucket = aws_s3_bucket.tf-payment-service-staging-bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Access Logging
resource "aws_s3_bucket_logging" "tf-payment-service-staging-logging" {
  bucket = aws_s3_bucket.tf-payment-service-staging-bucket.id

  target_bucket = aws_s3_bucket.tf-payment-service-staging-logs.id
  target_prefix = "s3-access-logs/"
}

# Logging Bucket
resource "aws_s3_bucket" "tf-payment-service-staging-logs" {
  bucket = "tf-payment-service-staging-logs-${data.aws_caller_identity.current.account_id}"

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-logs"
    }
  )
}

# Block Public Access for Logs Bucket
resource "aws_s3_bucket_public_access_block" "tf-payment-service-staging-logs-pab" {
  bucket = aws_s3_bucket.tf-payment-service-staging-logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Enable Versioning for Logs
resource "aws_s3_bucket_versioning" "tf-payment-service-staging-logs-versioning" {
  bucket = aws_s3_bucket.tf-payment-service-staging-logs.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt Logs Bucket
resource "aws_s3_bucket_server_side_encryption_configuration" "tf-payment-service-staging-logs-sse" {
  bucket = aws_s3_bucket.tf-payment-service-staging-logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.tf-payment-service-staging-s3-key.arn
    }
    bucket_key_enabled = true
  }
}

# Bucket Policy - Deny Unencrypted Uploads
resource "aws_s3_bucket_policy" "tf-payment-service-staging-policy" {
  bucket = aws_s3_bucket.tf-payment-service-staging-bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyUnencryptedObjectUploads"
        Effect = "Deny"
        Principal = "*"
        Action = "s3:PutObject"
        Resource = "${aws_s3_bucket.tf-payment-service-staging-bucket.arn}/*"
        Condition = {
          StringNotEquals = {
            "s3:x-amz-server-side-encryption" = "aws:kms"
          }
        }
      },
      {
        Sid    = "DenyIncorrectKmsKey"
        Effect = "Deny"
        Principal = "*"
        Action = "s3:PutObject"
        Resource = "${aws_s3_bucket.tf-payment-service-staging-bucket.arn}/*"
        Condition = {
          StringNotEquals = {
            "s3:x-amz-server-side-encryption-aws-kms-key-id" = aws_kms_key.tf-payment-service-staging-s3-key.arn
          }
        }
      },
      {
        Sid    = "DenyUnSecuredTransport"
        Effect = "Deny"
        Principal = "*"
        Action = "s3:*"
        Resource = [
          aws_s3_bucket.tf-payment-service-staging-bucket.arn,
          "${aws_s3_bucket.tf-payment-service-staging-bucket.arn}/*"
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}

# Lifecycle Policy - Transition to Glacier after 90 days, delete after 365 days
resource "aws_s3_bucket_lifecycle_configuration" "tf-payment-service-staging-lifecycle" {
  bucket = aws_s3_bucket.tf-payment-service-staging-bucket.id

  rule {
    id     = "archive-old-documents"
    status = "Enabled"

    filter {
      prefix = "documents/"
    }

    transitions = [
      {
        days          = 90
        storage_class = "GLACIER"
      },
      {
        days          = 180
        storage_class = "DEEP_ARCHIVE"
      }
    ]

    expiration {
      days = 365
    }

    noncurrent_version_transitions = [
      {
        noncurrent_days = 30
        storage_class   = "GLACIER"
      }
    ]

    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }

  rule {
    id     = "cleanup-temp-files"
    status = "Enabled"

    filter {
      prefix = "temp/"
    }

    expiration {
      days = 7
    }
  }
}

# VPC Endpoint for S3
resource "aws_vpc_endpoint" "tf-payment-service-staging-s3" {
  vpc_id            = var.vpc_id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"

  route_table_ids = var.private_route_table_ids

  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-s3-endpoint"
    }
  )
}

# S3 VPC Endpoint Policy
resource "aws_vpc_endpoint_policy" "tf-payment-service-staging-s3" {
  vpc_endpoint_id = aws_vpc_endpoint.tf-payment-service-staging-s3.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = "*"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.tf-payment-service-staging-bucket.arn,
          "${aws_s3_bucket.tf-payment-service-staging-bucket.arn}/*"
        ]
      }
    ]
  })
}

# KMS Key for S3 Encryption
resource "aws_kms_key" "tf-payment-service-staging-s3-key" {
  description             = "KMS key for S3 bucket encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = local.common_tags
}

# KMS Key Alias
resource "aws_kms_alias" "tf-payment-service-staging-s3-key-alias" {
  name          = "alias/tf-payment-staging-s3-key"
  target_key_id = aws_kms_key.tf-payment-service-staging-s3-key.key_id
}

# KMS Key Policy
resource "aws_kms_key_policy" "tf-payment-service-staging-s3-key-policy" {
  key_id = aws_kms_key.tf-payment-service-staging-s3-key.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM policies"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow S3 to use the key"
        Effect = "Allow"
        Principal = {
          Service = "s3.amazonaws.com"
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey"
        ]
        Resource = "*"
      },
      {
        Sid    = "Allow EC2 instances to use the key"
        Effect = "Allow"
        Principal = {
          AWS = aws_iam_role.tf-payment-service-staging-role.arn
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })
}

# IAM Policy for EC2 to access S3
resource "aws_iam_role_policy" "tf-payment-service-staging-s3-policy" {
  name   = "tf-payment-service-staging-s3-policy"
  role   = aws_iam_role.tf-payment-service-staging-role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ListS3Bucket"
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketVersioning",
          "s3:GetBucketLocation"
        ]
        Resource = aws_s3_bucket.tf-payment-service-staging-bucket.arn
      },
      {
        Sid    = "ReadWriteS3Objects"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:GetObjectVersion"
        ]
        Resource = "${aws_s3_bucket.tf-payment-service-staging-bucket.arn}/*"
      },
      {
        Sid    = "UseKMSKey"
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = aws_kms_key.tf-payment-service-staging-s3-key.arn
      }
    ]
  })
}

# Data source for AWS Account ID
data "aws_caller_identity" "current" {}
