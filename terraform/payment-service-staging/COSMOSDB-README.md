# Cosmos DB README

## Azure Cosmos DB for Payment Service

### Overview

**Database**: Cosmos DB (Core SQL API)  
**Throughput Mode**: Autoscale (400-4000 RU/s)  
**Replication**: Multi-region (US East, US West)  
**Encryption**: Customer-Managed Key (CMK) via Azure Key Vault  
**Compliance**: SOC2, HIPAA

### Containers

#### 1. Orders Container
```
Partition Key: /orderId
TTL: 30 days (2,592,000 seconds)
Purpose: Store order documents including items, shipping, status
Unique Key: orderId
Indexes: Consistent indexing on all properties
```

#### 2. Transactions Container
```
Partition Key: /transactionId
TTL: 90 days (7,776,000 seconds)
Purpose: Store payment transaction records for audit trail
Unique Key: transactionId
Indexes: Consistent indexing for transaction queries
```

#### 3. Customers Container
```
Partition Key: /customerId
TTL: None (permanent)
Purpose: Store customer profiles, addresses, preferences
Unique Keys: customerId, email
Indexes: Full indexing for customer searches
```

### Security Features

- **Private Endpoint**: All traffic routed through Azure private network
- **Network Rules**: Public access denied, only private subnet access
- **Customer-Managed Key**: RSA-4096 key stored in Azure Key Vault
- **Encryption**:
  - At-rest: AES-256 with CMK
  - In-transit: TLS 1.2+
- **Diagnostic Logs**: 30-day retention in Log Analytics

### Monitoring & Alerts

| Alert | Threshold | Severity |
|-------|-----------|----------|
| High Request Rate | >10,000 req/min | Medium |
| Request Throttling | >4000 RU/s | Medium |
| High Latency | >500ms avg | High |
| Replication Lag | >5 seconds | Medium |

### Throughput Costs

**Autoscale Mode (400-4000 RU/s)**:
- Minimum: 400 RU/s = ~$0.24/hour
- Maximum: 4000 RU/s = ~$2.40/hour
- Average (staging): ~$15-20/day

### Backup & Disaster Recovery

- **Backup Type**: Continuous (Point-in-Time Recovery)
- **Retention**: 7 days (minimum)
- **Geo-Redundancy**: Enabled (stored in secondary region)
- **RPO**: < 1 hour
- **RTO**: < 1 hour

### Connection Strings

**SQL API**:
```
AccountEndpoint=https://tf-payment-staging-cosmosdb.documents.azure.com:443/;
AccountKey=<PRIMARY_KEY>;
```

**MongoDB API** (if enabled):
```
mongodb+srv://tf-payment-staging-cosmosdb:<PASSWORD>@tf-payment-staging-cosmosdb.mongo.cosmos.azure.com:10255/?ssl=true&retryWrites=false
```

### Performance Tuning

1. **Request Rate Optimization**:
   - Batch write operations
   - Use stored procedures for multi-document transactions
   - Implement pagination for large result sets

2. **RU Consumption**:
   - 1 KB document read = ~1 RU
   - 1 KB document write = ~5-10 RU
   - Query cost depends on complexity

3. **Scaling**:
   - Autoscale handles burst traffic automatically
   - Manual throughput adjustment in Azure portal

### Compliance Notes

✅ **SOC2 Certified**:
- Encryption at-rest with CMK
- Encryption in-transit (TLS 1.2+)
- Diagnostic logging to Log Analytics
- Private endpoint (no public access)
- Automated backups with geo-redundancy

✅ **HIPAA Compliant** (if required):
- HIPAA Business Associate Agreement (BAA) available
- Audit logging enabled
- Data residency controls

### Deployment Prerequisites

```hcl
# Required Terraform variables
resource_group_name       = "payment-service-rg"
azure_region              = "eastus"
virtual_network_id        = "/subscriptions/.../virtualNetworks/payment-vnet"
private_subnet_id         = "/subscriptions/.../subnets/private-subnet"
cosmos_private_dns_zone_id = "/subscriptions/.../privateDnsZones/privatelink.documents.azure.com"
action_group_id           = "/subscriptions/.../actionGroups/payment-alerts"
```

### Usage Example (Node.js)

```javascript
const { CosmosClient } = require("@azure/cosmos");

const client = new CosmosClient({
  endpoint: "https://tf-payment-staging-cosmosdb.documents.azure.com:443/",
  key: "<PRIMARY_KEY>"
});

const database = client.database("payment-service-db");
const ordersContainer = database.container("orders");

// Create order
await ordersContainer.items.create({
  orderId: "order-12345",
  customerId: "customer-789",
  items: [...],
  total: 99.99,
  status: "pending"
});

// Query orders
const { resources: orders } = await ordersContainer.items
  .query("SELECT * FROM c WHERE c.customerId = @customerId", {
    parameters: [{ name: "@customerId", value: "customer-789" }]
  })
  .fetchAll();
```

### Support & Documentation

- **Azure Cosmos DB**: https://learn.microsoft.com/en-us/azure/cosmos-db/
- **Pricing Calculator**: https://azure.microsoft.com/en-us/pricing/details/cosmos-db/
- **Monitoring Guide**: https://learn.microsoft.com/en-us/azure/cosmos-db/monitor-cosmos-db
