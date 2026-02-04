# S3 Bucket Variables

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "vpc_id" {
  description = "VPC ID for S3 VPC endpoint"
  type        = string
}

variable "private_route_table_ids" {
  description = "Private route table IDs for S3 VPC endpoint"
  type        = list(string)
}

variable "s3_versioning_enabled" {
  description = "Enable S3 bucket versioning"
  type        = bool
  default     = true
}

variable "s3_logging_enabled" {
  description = "Enable S3 access logging"
  type        = bool
  default     = true
}

variable "s3_lifecycle_enabled" {
  description = "Enable S3 lifecycle policies"
  type        = bool
  default     = true
}

variable "s3_archive_days" {
  description = "Days before archiving to Glacier"
  type        = number
  default     = 90
}

variable "s3_deep_archive_days" {
  description = "Days before moving to Deep Archive"
  type        = number
  default     = 180
}

variable "s3_expiration_days" {
  description = "Days before expiring objects"
  type        = number
  default     = 365
}

variable "kms_key_rotation_enabled" {
  description = "Enable KMS key rotation"
  type        = bool
  default     = true
}
