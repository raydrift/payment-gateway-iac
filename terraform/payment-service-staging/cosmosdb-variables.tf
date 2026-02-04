# Additional Variables for Cosmos DB

variable "azure_region" {
  description = "Azure region for resources"
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Azure Resource Group name"
  type        = string
}

variable "cosmos_max_throughput" {
  description = "Maximum RU/s for autoscale (400-4000)"
  type        = number
  default     = 4000
}

variable "private_subnet_id" {
  description = "Private subnet ID for Cosmos DB private endpoint"
  type        = string
}

variable "virtual_network_id" {
  description = "Virtual Network ID"
  type        = string
}

variable "cosmos_private_dns_zone_id" {
  description = "Private DNS Zone ID for Cosmos DB"
  type        = string
}

variable "action_group_id" {
  description = "Action Group ID for metric alerts"
  type        = string
}

variable "cosmos_backup_interval_minutes" {
  description = "Backup interval in minutes"
  type        = number
  default     = 240  # 4 hours
}

variable "cosmos_backup_retention_days" {
  description = "Backup retention in days"
  type        = number
  default     = 30
}

variable "enable_free_tier" {
  description = "Enable Cosmos DB free tier (400 RU/s, 25GB storage)"
  type        = bool
  default     = false
}
