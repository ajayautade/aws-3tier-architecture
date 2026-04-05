#!/bin/bash
# -----------------------------------------------
# Initialize Terraform Backend Resources
# Creates S3 bucket and DynamoDB table for state
# -----------------------------------------------

set -e

AWS_REGION="us-east-1"
BUCKET_NAME="ajay-terraform-state-2025"
DYNAMO_TABLE="terraform-state-lock"

echo "Creating S3 bucket for Terraform state..."
aws s3api create-bucket \
    --bucket $BUCKET_NAME \
    --region $AWS_REGION

# Enable versioning
aws s3api put-bucket-versioning \
    --bucket $BUCKET_NAME \
    --versioning-configuration Status=Enabled

# Enable encryption
aws s3api put-bucket-encryption \
    --bucket $BUCKET_NAME \
    --server-side-encryption-configuration '{
        "Rules": [{
            "ApplyServerSideEncryptionByDefault": {
                "SSEAlgorithm": "AES256"
            }
        }]
    }'

echo "Creating DynamoDB table for state locking..."
aws dynamodb create-table \
    --table-name $DYNAMO_TABLE \
    --attribute-definitions AttributeName=LockID,AttributeType=S \
    --key-schema AttributeName=LockID,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    --region $AWS_REGION

echo ""
echo "Backend resources created successfully!"
echo "  S3 Bucket:      $BUCKET_NAME"
echo "  DynamoDB Table:  $DYNAMO_TABLE"
