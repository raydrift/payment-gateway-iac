# Outputs for Cosmos DB Infrastructure

output "cosmos_account_id" {
  description = "Cosmos DB Account ID"
  value       = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.id
}

output "cosmos_account_name" {
  description = "Cosmos DB Account name"
  value       = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.name
}

output "cosmos_endpoint" {
  description = "Cosmos DB endpoint URL"
  value       = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.endpoint
  sensitive   = true
}

output "cosmos_primary_key" {
  description = "Cosmos DB primary key"
  value       = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.primary_key
  sensitive   = true
}

output "cosmos_primary_connection_string" {
  description = "Cosmos DB primary connection string"
  value       = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.primary_connection_string
  sensitive   = true
}

output "cosmos_database_id" {
  description = "Cosmos DB database ID"
  value       = azurerm_cosmosdb_sql_database.tf-payment-service-staging-db.id
}

output "cosmos_orders_container_id" {
  description = "Orders container ID"
  value       = azurerm_cosmosdb_sql_container.tf-payment-service-staging-orders.id
}

output "cosmos_transactions_container_id" {
  description = "Transactions container ID"
  value       = azurerm_cosmosdb_sql_container.tf-payment-service-staging-transactions.id
}

output "cosmos_customers_container_id" {
  description = "Customers container ID"
  value       = azurerm_cosmosdb_sql_container.tf-payment-service-staging-customers.id
}

output "cosmos_private_endpoint_id" {
  description = "Cosmos DB Private Endpoint ID"
  value       = azurerm_private_endpoint.tf-payment-service-staging-cosmos-pep.id
}

output "key_vault_id" {
  description = "Key Vault ID for CMK"
  value       = azurerm_key_vault.tf-payment-service-staging-kv.id
}

output "log_analytics_workspace_id" {
  description = "Log Analytics Workspace ID"
  value       = azurerm_log_analytics_workspace.tf-payment-service-staging-cosmos-logs.id
}

output "cosmos_connection_string" {
  description = "Application connection string for Cosmos DB"
  value       = "mongodb+srv://${azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.name}:${azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.primary_key}@${azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.name}.mongo.cosmos.azure.com:10255/?ssl=true&retryWrites=false&maxIdleTimeMS=120000&appName=payment-service"
  sensitive   = true
}
