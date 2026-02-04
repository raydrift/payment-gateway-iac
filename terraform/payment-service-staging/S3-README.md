# S3 Bucket Documentation

## Amazon S3 for Payment Service

### Overview

**Purpose**: Store order documents, receipts, invoices, transaction logs, and audit trails  
**Bucket Type**: Private with VPC endpoint access only  
**Encryption**: Server-side encryption with customer-managed KMS keys  
**Versioning**: Enabled for data protection  
**Lifecycle**: Automatic archival to Glacier/Deep Archive  
**Compliance**: SOC2, HIPAA, PCI-DSS

### Architecture

```
Payment Service (EC2 Instances)
         ↓
    VPC Endpoint
         ↓
    S3 Bucket (private, encrypted)
         ↓
    ├─ Current Objects (hot storage)
    ├─ Glacier Archive (90+ days)
    ├─ Deep Archive (180+ days)
    └─ Access Logs
```

### Bucket Configuration

**Main Bucket**:
- Name: `tf-payment-service-staging-{ACCOUNT_ID}`
- Region: us-east-1
- Versioning: Enabled
- Encryption: AES-256 with KMS
- Public Access: Blocked
- Access Logging: Enabled

**Logging Bucket**:
- Name: `tf-payment-service-staging-logs-{ACCOUNT_ID}`
- Stores: S3 access logs
- Retention: 30 days (via lifecycle)

### Security Features

✅ **Encryption**:
- Server-side encryption with customer-managed KMS key (AES-256)
- Bucket key enabled for performance
- Enforced via bucket policy
- KMS key rotation: Enabled (annual)

✅ **Access Control**:
- Public access: Blocked at bucket level
- Private subnet access only via VPC endpoint
- EC2 IAM role-based access
- SSL/TLS required (enforced by bucket policy)

✅ **Audit & Logging**:
- S3 access logs to logging bucket
- CloudTrail integration ready
- Object versioning for audit trail

### Containers/Prefixes

```
s3://bucket/
├── documents/           (retention: 365 days, archive: 90d)
│   ├── orders/         (order receipts, invoices)
│   ├── transactions/   (transaction confirmations)
│   └── receipts/       (payment receipts)
├── logs/               (retention: 30 days)
│   ├── application/    (app logs)
│   └── audit/          (audit logs)
├── backups/            (retention: 90 days)
│   └── database/       (RDS snapshots)
└── temp/               (retention: 7 days)
    └── processing/     (temporary files)
```

### Lifecycle Policies

**Rule 1: Archive Documents**
- Transition to Glacier: 90 days
- Transition to Deep Archive: 180 days
- Delete: 365 days
- Noncurrent versions: Delete after 90 days

**Rule 2: Cleanup Temporary Files**
- Delete temp/: 7 days
- Delete incomplete multipart uploads: 7 days

### VPC Endpoint

**Type**: Gateway endpoint (no additional cost)  
**Service**: S3  
**Access**: Private subnets via route table  
**Benefits**:
- No internet gateway required
- Traffic stays within AWS network
- No data transfer charges

### Cost Estimate

| Component | Monthly Cost |
|-----------|-------------|
| S3 Storage (100GB) | $2.30 |
| Data Transfer (out) | $0.09/GB |
| Versioning (overhead) | $2.30 |
| KMS Encryption | $1.00 |
| Access Logging | $0.50 |
| **Total** | ~$8-15/month |

### IAM Permissions

**EC2 Instance Profile Permissions**:
```json
{
  "Effect": "Allow",
  "Action": [
    "s3:GetObject",
    "s3:PutObject",
    "s3:DeleteObject",
    "s3:ListBucket",
    "s3:GetBucketVersioning",
    "s3:GetObjectVersion"
  ],
  "Resource": [
    "arn:aws:s3:::bucket-name",
    "arn:aws:s3:::bucket-name/*"
  ]
}
```

### Usage Example (Node.js)

```javascript
const AWS = require('aws-sdk');
const s3 = new AWS.S3();

// Upload order document
async function uploadOrderDocument(orderId, fileBuffer) {
  const params = {
    Bucket: 'tf-payment-service-staging-{ACCOUNT_ID}',
    Key: `documents/orders/${orderId}.pdf`,
    Body: fileBuffer,
    ServerSideEncryption: 'aws:kms',
    SSEKMSKeyId: 'arn:aws:kms:us-east-1:ACCOUNT:key/KEY_ID',
    ContentType: 'application/pdf',
    Metadata: {
      'order-id': orderId,
      'uploaded-at': new Date().toISOString()
    }
  };

  return s3.upload(params).promise();
}

// Download order document
async function downloadOrderDocument(orderId) {
  const params = {
    Bucket: 'tf-payment-service-staging-{ACCOUNT_ID}',
    Key: `documents/orders/${orderId}.pdf`
  };

  const object = await s3.getObject(params).promise();
  return object.Body;
}

// List objects in prefix
async function listOrderDocuments(orderId) {
  const params = {
    Bucket: 'tf-payment-service-staging-{ACCOUNT_ID}',
    Prefix: `documents/orders/`
  };

  const data = await s3.listObjectsV2(params).promise();
  return data.Contents;
}
```

### Usage Example (Python/Boto3)

```python
import boto3

s3_client = boto3.client('s3')

# Upload
s3_client.put_object(
    Bucket='tf-payment-service-staging-{ACCOUNT_ID}',
    Key='documents/orders/order-12345.pdf',
    Body=file_content,
    ServerSideEncryption='aws:kms',
    Metadata={'order-id': 'order-12345'}
)

# Download
response = s3_client.get_object(
    Bucket='tf-payment-service-staging-{ACCOUNT_ID}',
    Key='documents/orders/order-12345.pdf'
)
file_content = response['Body'].read()

# List
response = s3_client.list_objects_v2(
    Bucket='tf-payment-service-staging-{ACCOUNT_ID}',
    Prefix='documents/orders/'
)
```

### Monitoring

**CloudWatch Metrics** (optional):
- Number of objects
- Storage size
- Request metrics

**S3 Access Logs**:
- Stored in logging bucket
- Includes: requester, operation, result, timestamp
- Analyze with Athena for access patterns

### Compliance

✅ **SOC2**:
- Encryption at rest (KMS)
- Encryption in transit (SSL/TLS)
- Access control (IAM)
- Audit logging enabled

✅ **HIPAA**:
- Encryption required
- Access logging
- Versioning enabled
- Private access only

✅ **PCI-DSS**:
- Encryption of sensitive data
- Access restricted
- Audit trail maintained

### Disaster Recovery

**Backup Strategy**:
- Versioning enabled (keep all versions)
- Cross-region replication: Optional
- Point-in-time recovery: Via versions

**Recovery Time Objective (RTO)**: Minutes  
**Recovery Point Objective (RPO)**: Seconds

### Optimization Tips

1. **Enable S3 Intelligent-Tiering** for variable access patterns
2. **Use Multipart Upload** for large files (>100MB)
3. **Enable S3 Transfer Acceleration** for faster uploads
4. **Use CloudFront** for frequent read access
5. **Implement S3 Batch Operations** for bulk changes

### Troubleshooting

| Issue | Solution |
|-------|----------|
| AccessDenied | Check IAM policy, KMS permissions |
| SlowTransfer | Use multipart upload, VPC endpoint |
| High costs | Review lifecycle policies, delete unused |
| Encryption errors | Verify KMS key permissions |

### Support & Documentation

- **AWS S3**: https://docs.aws.amazon.com/s3/
- **S3 Pricing**: https://aws.amazon.com/s3/pricing/
- **KMS Encryption**: https://docs.aws.amazon.com/s3/latest/userguide/server-side-encryption.html
