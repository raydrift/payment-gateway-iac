# Azure Cosmos DB Infrastructure for Payment Service
# Document database for order and transaction storage
# API: Core (SQL)
# Throughput: Autoscale (400-4000 RU/s)

# Azure Provider version constraint
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
  }
}

# Cosmos DB Account
resource "azurerm_cosmosdb_account" "tf-payment-service-staging-cosmosdb" {
  name                      = "tf-payment-staging-cosmosdb"
  location                  = var.azure_region
  resource_group_name       = var.resource_group_name
  offer_type                = "Standard"
  kind                      = "GlobalDocumentDB"
  automatic_failover_enabled = true
  
  # API Configuration
  capabilities {
    name = "EnableServerless"
  }

  consistency_policy {
    consistency_level       = "BoundedStaleness"
    max_interval_in_seconds = 10
    max_staleness_prefix    = 200
  }

  # Geo-replication (primary + secondary)
  geo_location {
    location          = var.azure_region
    failover_priority = 0
    zone_redundant    = true
  }

  geo_location {
    location          = "westus"
    failover_priority = 1
    zone_redundant    = true
  }

  # Encryption
  cmk_key_vault_key_id = azurerm_key_vault_key.tf-payment-service-staging-key.id

  # Network security
  public_network_access_enabled = false
  
  # Backup
  backup {
    type                = "Continuous"
    tier                = "Continuous7Days"
    storage_redundancy  = "Geo"
  }

  # Monitoring
  ip_range_filter = ""
  
  tags = merge(
    local.common_tags,
    {
      Name = "tf-payment-service-staging-cosmosdb"
    }
  )
}

# SQL Database
resource "azurerm_cosmosdb_sql_database" "tf-payment-service-staging-db" {
  name                = "payment-service-db"
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.name

  autoscale_settings {
    max_throughput = var.cosmos_max_throughput
  }

  depends_on = [azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb]
}

# Orders Container
resource "azurerm_cosmosdb_sql_container" "tf-payment-service-staging-orders" {
  name                = "orders"
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.name
  database_name       = azurerm_cosmosdb_sql_database.tf-payment-service-staging-db.name
  
  partition_key_path = "/orderId"
  partition_key_version = 2
  
  # Unique keys for order uniqueness
  unique_key {
    paths = ["/orderId"]
  }

  # Indexing policy
  indexing_policy {
    indexing_mode = "Consistent"
    
    included_path {
      path = "/*"
    }

    excluded_path {
      path = "/\"_etag\"/?"
    }
  }

  # Time to live (30 days for deleted orders)
  default_ttl = 2592000

  depends_on = [azurerm_cosmosdb_sql_database.tf-payment-service-staging-db]
}

# Transactions Container
resource "azurerm_cosmosdb_sql_container" "tf-payment-service-staging-transactions" {
  name                = "transactions"
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.name
  database_name       = azurerm_cosmosdb_sql_database.tf-payment-service-staging-db.name
  
  partition_key_path = "/transactionId"
  partition_key_version = 2
  
  unique_key {
    paths = ["/transactionId"]
  }

  indexing_policy {
    indexing_mode = "Consistent"
    
    included_path {
      path = "/*"
    }

    excluded_path {
      path = "/\"_etag\"/?"
    }
  }

  default_ttl = 7776000  # 90 days

  depends_on = [azurerm_cosmosdb_sql_database.tf-payment-service-staging-db]
}

# Customers Container
resource "azurerm_cosmosdb_sql_container" "tf-payment-service-staging-customers" {
  name                = "customers"
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.name
  database_name       = azurerm_cosmosdb_sql_database.tf-payment-service-staging-db.name
  
  partition_key_path = "/customerId"
  partition_key_version = 2
  
  unique_key {
    paths = ["/customerId"]
    paths = ["/email"]
  }

  indexing_policy {
    indexing_mode = "Consistent"
    
    included_path {
      path = "/*"
    }

    excluded_path {
      path = "/\"_etag\"/?"
    }
  }

  default_ttl = -1  # No automatic expiration

  depends_on = [azurerm_cosmosdb_sql_database.tf-payment-service-staging-db]
}

# Private Endpoint for Cosmos DB
resource "azurerm_private_endpoint" "tf-payment-service-staging-cosmos-pep" {
  name                = "tf-payment-staging-cosmos-pep"
  location            = var.azure_region
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_subnet_id

  private_service_connection {
    name                           = "tf-payment-staging-cosmos-psc"
    private_connection_resource_id = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.id
    subresource_names              = ["Sql"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "tf-payment-staging-cosmos-dns"
    private_dns_zone_ids = [var.cosmos_private_dns_zone_id]
  }

  tags = local.common_tags
}

# Network Rule - Deny all public access
resource "azurerm_cosmosdb_firewall_rule" "tf-payment-service-staging-deny-public" {
  name                   = "DenyPublicAccess"
  cosmosdb_account_name  = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.name
  resource_group_name    = var.resource_group_name
  start_ip_address       = "255.255.255.255"
  end_ip_address         = "255.255.255.254"

  depends_on = [azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb]
}

# Virtual Network Rule for private endpoint
resource "azurerm_cosmosdb_virtual_network_rule" "tf-payment-service-staging-vnet-rule" {
  name                = "tf-payment-staging-vnet-rule"
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.name
  virtual_network_id  = var.virtual_network_id
  subnet_id           = var.private_subnet_id
}
