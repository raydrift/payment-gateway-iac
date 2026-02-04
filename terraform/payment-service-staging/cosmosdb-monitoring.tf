# Monitoring and Backup for Cosmos DB

# Log Analytics Workspace for Cosmos DB Diagnostics
resource "azurerm_log_analytics_workspace" "tf-payment-service-staging-cosmos-logs" {
  name                = "tf-payment-staging-cosmos-logs"
  location            = var.azure_region
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = 30

  tags = local.common_tags
}

# Diagnostic Settings for Cosmos DB
resource "azurerm_monitor_diagnostic_setting" "tf-payment-service-staging-cosmos-diag" {
  name                       = "tf-payment-staging-cosmos-diag"
  target_resource_id         = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.tf-payment-service-staging-cosmos-logs.id

  enabled_log {
    category = "DataPlaneRequests"
    
    retention_policy {
      days    = 30
      enabled = true
    }
  }

  enabled_log {
    category = "MongoRequests"
    
    retention_policy {
      days    = 30
      enabled = true
    }
  }

  enabled_log {
    category = "QueryRuntimeStatistics"
    
    retention_policy {
      days    = 30
      enabled = true
    }
  }

  metric {
    category = "Requests"
    enabled  = true
    
    retention_policy {
      days    = 30
      enabled = true
    }
  }

  metric {
    category = "MongoRequests"
    enabled  = true
    
    retention_policy {
      days    = 30
      enabled = true
    }
  }

  depends_on = [azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb]
}

# Metric Alert - High Request Rate
resource "azurerm_monitor_metric_alert" "tf-payment-service-staging-high-requests" {
  name                = "tf-payment-staging-high-requests"
  resource_group_name = var.resource_group_name
  scopes              = [azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.id]
  description         = "Alert when Cosmos DB request rate is high"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"

  criteria {
    metric_name      = "TotalRequests"
    metric_namespace = "Microsoft.DocumentDB/databaseAccounts"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = 10000
  }

  action {
    action_group_id = var.action_group_id
  }
}

# Metric Alert - 400-RU Throttling
resource "azurerm_monitor_metric_alert" "tf-payment-service-staging-throttling" {
  name                = "tf-payment-staging-throttling"
  resource_group_name = var.resource_group_name
  scopes              = [azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.id]
  description         = "Alert when requests are throttled (400)"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT5M"

  criteria {
    metric_name      = "TotalRequestUnits"
    metric_namespace = "Microsoft.DocumentDB/databaseAccounts"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = 4000  # Max RU/s
  }

  action {
    action_group_id = var.action_group_id
  }
}

# Metric Alert - High Latency
resource "azurerm_monitor_metric_alert" "tf-payment-service-staging-high-latency" {
  name                = "tf-payment-staging-cosmos-latency"
  resource_group_name = var.resource_group_name
  scopes              = [azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.id]
  description         = "Alert when Cosmos DB latency is high (>500ms)"
  severity            = 3
  frequency           = "PT5M"
  window_size         = "PT15M"

  criteria {
    metric_name      = "ServerSideLatency"
    metric_namespace = "Microsoft.DocumentDB/databaseAccounts"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 500  # milliseconds
  }

  action {
    action_group_id = var.action_group_id
  }
}

# Metric Alert - Replication Lag
resource "azurerm_monitor_metric_alert" "tf-payment-service-staging-replication-lag" {
  name                = "tf-payment-staging-replication-lag"
  resource_group_name = var.resource_group_name
  scopes              = [azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.id]
  description         = "Alert when replication lag is high"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"

  criteria {
    metric_name      = "ReplicationLatency"
    metric_namespace = "Microsoft.DocumentDB/databaseAccounts"
    aggregation      = "Maximum"
    operator         = "GreaterThan"
    threshold        = 5000  # milliseconds
  }

  action {
    action_group_id = var.action_group_id
  }
}
