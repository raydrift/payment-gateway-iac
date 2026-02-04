# Key Vault for Cosmos DB Encryption Keys
# Customer-Managed Key (CMK) for at-rest encryption

resource "azurerm_key_vault" "tf-payment-service-staging-kv" {
  name                        = "tf-payment-staging-kv"
  location                    = var.azure_region
  resource_group_name         = var.resource_group_name
  tenant_id                   = data.azurerm_client_config.current.tenant_id
  sku_name                    = "standard"
  enabled_for_disk_encryption = true
  purge_protection_enabled    = true
  soft_delete_retention_days  = 90

  network_acls {
    default_action             = "Deny"
    bypass                     = "AzureServices"
    virtual_network_subnet_ids = [var.private_subnet_id]
  }

  tags = local.common_tags
}

# Key Vault Access Policy for Cosmos DB
resource "azurerm_key_vault_access_policy" "tf-payment-service-staging-cosmos-policy" {
  key_vault_id       = azurerm_key_vault.tf-payment-service-staging-kv.id
  tenant_id          = data.azurerm_client_config.current.tenant_id
  object_id          = azurerm_cosmosdb_account.tf-payment-service-staging-cosmosdb.identity[0].principal_id
  
  key_permissions = [
    "Get",
    "Unwrap Key",
    "Wrap Key"
  ]
}

# Generate RSA Key
resource "azurerm_key_vault_key" "tf-payment-service-staging-key" {
  name            = "tf-payment-staging-key"
  key_vault_id    = azurerm_key_vault.tf-payment-service-staging-kv.id
  key_type        = "RSA"
  key_size        = 4096
  
  key_opts = [
    "decrypt",
    "encrypt",
    "sign",
    "unwrapKey",
    "verify",
    "wrapKey"
  ]

  depends_on = [azurerm_key_vault_access_policy.tf-payment-service-staging-cosmos-policy]
}

# Managed Identity for Cosmos DB
resource "azurerm_user_assigned_identity" "tf-payment-service-staging-identity" {
  name                = "tf-payment-staging-identity"
  location            = var.azure_region
  resource_group_name = var.resource_group_name

  tags = local.common_tags
}

# Data source for current context
data "azurerm_client_config" "current" {}
