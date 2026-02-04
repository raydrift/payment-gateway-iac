# S3 Bucket Outputs

output "s3_bucket_id" {
  description = "S3 bucket ID"
  value       = aws_s3_bucket.tf-payment-service-staging-bucket.id
}

output "s3_bucket_arn" {
  description = "S3 bucket ARN"
  value       = aws_s3_bucket.tf-payment-service-staging-bucket.arn
}

output "s3_bucket_domain_name" {
  description = "S3 bucket domain name"
  value       = aws_s3_bucket.tf-payment-service-staging-bucket.bucket_domain_name
}

output "s3_bucket_regional_domain_name" {
  description = "S3 bucket regional domain name"
  value       = aws_s3_bucket.tf-payment-service-staging-bucket.bucket_regional_domain_name
}

output "s3_logs_bucket_id" {
  description = "S3 logs bucket ID"
  value       = aws_s3_bucket.tf-payment-service-staging-logs.id
}

output "s3_logs_bucket_arn" {
  description = "S3 logs bucket ARN"
  value       = aws_s3_bucket.tf-payment-service-staging-logs.arn
}

output "s3_vpc_endpoint_id" {
  description = "S3 VPC endpoint ID"
  value       = aws_vpc_endpoint.tf-payment-service-staging-s3.id
}

output "s3_kms_key_id" {
  description = "KMS key ID for S3 encryption"
  value       = aws_kms_key.tf-payment-service-staging-s3-key.id
}

output "s3_kms_key_arn" {
  description = "KMS key ARN for S3 encryption"
  value       = aws_kms_key.tf-payment-service-staging-s3-key.arn
}

output "s3_bucket_name" {
  description = "S3 bucket name (for application use)"
  value       = aws_s3_bucket.tf-payment-service-staging-bucket.id
}

output "s3_region" {
  description = "S3 bucket region"
  value       = var.aws_region
}
