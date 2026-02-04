#!/bin/bash
# User data script for Payment Service instances
# Environment: ${environment}
# Application: ${app_name}

set -e

# Update system
yum update -y

# Install CloudWatch agent
wget https://s3.amazonaws.com/amazoncloudwatch-agent/amazon_linux/amd64/latest/amazon-cloudwatch-agent.rpm
rpm -U ./amazon-cloudwatch-agent.rpm

# Install Node.js 20 (for API microservice)
curl -sL https://rpm.nodesource.com/setup_20.x | bash -
yum install -y nodejs

# Install Java 21 (for Auth microservice)
yum install -y java-21-amazon-corretto-devel

# Create application directory
mkdir -p /opt/${app_name}
cd /opt/${app_name}

# Set environment variables
echo "ENVIRONMENT=${environment}" >> /etc/environment
echo "APP_NAME=${app_name}" >> /etc/environment

# Configure CloudWatch Logs
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<EOF
{
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/${app_name}/*.log",
            "log_group_name": "/aws/${app_name}/${environment}/application",
            "log_stream_name": "{instance_id}"
          }
        ]
      }
    }
  }
}
EOF

# Start CloudWatch agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -s \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json

# Signal completion
echo "User data script completed successfully"
