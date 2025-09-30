#!/bin/bash

# CiteLens AI - AWS Setup Automation Script
# This script automates Steps 2-4 from README.md

set -e  # Exit on error

echo "=========================================="
echo "CiteLens AI - AWS Setup Script"
echo "=========================================="
echo ""

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get AWS account ID
echo "Step 1: Getting AWS Account ID..."
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
if [ -z "$AWS_ACCOUNT_ID" ]; then
    echo -e "${RED}Error: Could not get AWS account ID. Is AWS CLI configured?${NC}"
    exit 1
fi
echo -e "${GREEN}✓ AWS Account ID: $AWS_ACCOUNT_ID${NC}"
echo ""

# Set region
AWS_REGION="us-east-1"
echo "Using region: $AWS_REGION"
echo ""

# Step 2: Create S3 Bucket
echo "=========================================="
echo "Step 2: Creating S3 Bucket"
echo "=========================================="
BUCKET_NAME="citelens-demo-${AWS_ACCOUNT_ID}"

# Check if bucket exists
if aws s3 ls "s3://${BUCKET_NAME}" 2>&1 | grep -q 'NoSuchBucket'; then
    echo "Creating bucket: $BUCKET_NAME"

    # Create bucket
    aws s3api create-bucket \
        --bucket "$BUCKET_NAME" \
        --region "$AWS_REGION" 2>/dev/null || {
        echo -e "${YELLOW}Note: Bucket might already exist or error occurred${NC}"
    }

    # Enable versioning
    echo "Enabling versioning..."
    aws s3api put-bucket-versioning \
        --bucket "$BUCKET_NAME" \
        --versioning-configuration Status=Enabled

    # Add lifecycle configuration
    echo "Adding lifecycle rules..."
    SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
    aws s3api put-bucket-lifecycle-configuration \
        --bucket "$BUCKET_NAME" \
        --lifecycle-configuration file://"${SCRIPT_DIR}/s3-lifecycle.json"

    echo -e "${GREEN}✓ S3 bucket created and configured${NC}"
else
    echo -e "${YELLOW}Bucket $BUCKET_NAME already exists, skipping creation${NC}"
fi
echo ""

# Step 3: Create IAM Role
echo "=========================================="
echo "Step 3: Creating IAM Role"
echo "=========================================="
ROLE_NAME="CiteLensLambdaExecutionRole"

# Check if role exists
if aws iam get-role --role-name "$ROLE_NAME" 2>&1 | grep -q 'NoSuchEntity'; then
    echo "Creating IAM role: $ROLE_NAME"

    # Create trust policy
    TRUST_POLICY=$(cat <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": ["lambda.amazonaws.com", "states.amazonaws.com"]
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF
)

    # Create role
    aws iam create-role \
        --role-name "$ROLE_NAME" \
        --assume-role-policy-document "$TRUST_POLICY" \
        --description "Execution role for CiteLens AI Lambda functions"

    # Attach basic Lambda execution policy
    aws iam attach-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole

    echo -e "${GREEN}✓ IAM role created${NC}"
else
    echo -e "${YELLOW}Role $ROLE_NAME already exists, skipping creation${NC}"
fi
echo ""

# Create custom policy
echo "Creating custom IAM policy..."
POLICY_NAME="CiteLensLambdaPolicy"

# Check if policy exists
POLICY_ARN="arn:aws:iam::${AWS_ACCOUNT_ID}:policy/${POLICY_NAME}"
if aws iam get-policy --policy-arn "$POLICY_ARN" 2>&1 | grep -q 'NoSuchEntity'; then
    CUSTOM_POLICY=$(cat <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "bedrock:InvokeModel",
        "bedrock:InvokeModelWithResponseStream"
      ],
      "Resource": "arn:aws:bedrock:${AWS_REGION}::foundation-model/anthropic.claude-3-5-sonnet-20241022-v2:0"
    },
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject",
        "s3:ListBucket"
      ],
      "Resource": [
        "arn:aws:s3:::${BUCKET_NAME}",
        "arn:aws:s3:::${BUCKET_NAME}/*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "aoss:APIAccessAll"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "dynamodb:PutItem",
        "dynamodb:GetItem",
        "dynamodb:Query",
        "dynamodb:BatchWriteItem"
      ],
      "Resource": "arn:aws:dynamodb:${AWS_REGION}:${AWS_ACCOUNT_ID}:table/citelens-evaluations"
    },
    {
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ],
      "Resource": "arn:aws:logs:${AWS_REGION}:${AWS_ACCOUNT_ID}:*"
    }
  ]
}
EOF
)

    # Create policy
    aws iam create-policy \
        --policy-name "$POLICY_NAME" \
        --policy-document "$CUSTOM_POLICY" \
        --description "Custom policy for CiteLens AI Lambda functions"

    # Attach to role
    aws iam attach-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-arn "$POLICY_ARN"

    echo -e "${GREEN}✓ Custom IAM policy created and attached${NC}"
else
    echo -e "${YELLOW}Policy $POLICY_NAME already exists${NC}"
    # Try to attach anyway (idempotent)
    aws iam attach-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-arn "$POLICY_ARN" 2>/dev/null || true
fi
echo ""

# Step 4: Verify Setup
echo "=========================================="
echo "Step 4: Verifying Setup"
echo "=========================================="

echo "Checking Bedrock access..."
if aws bedrock list-foundation-models --region "$AWS_REGION" 2>&1 | grep -q claude-3-5; then
    echo -e "${GREEN}✓ Bedrock Claude 3.5 Sonnet access verified${NC}"
else
    echo -e "${YELLOW}⚠ Warning: Could not verify Bedrock access${NC}"
    echo "  Please ensure you have requested model access in the Bedrock console:"
    echo "  https://console.aws.amazon.com/bedrock/home?region=us-east-1#/modelaccess"
fi

echo "Checking S3 bucket..."
if aws s3 ls "s3://${BUCKET_NAME}" >/dev/null 2>&1; then
    echo -e "${GREEN}✓ S3 bucket accessible: $BUCKET_NAME${NC}"
else
    echo -e "${RED}✗ S3 bucket not accessible${NC}"
fi

echo "Checking IAM role..."
if aws iam get-role --role-name "$ROLE_NAME" >/dev/null 2>&1; then
    echo -e "${GREEN}✓ IAM role exists: $ROLE_NAME${NC}"
else
    echo -e "${RED}✗ IAM role not found${NC}"
fi

echo ""
echo "=========================================="
echo "Setup Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Update your .env file with:"
echo "   AWS_ACCOUNT_ID=$AWS_ACCOUNT_ID"
echo "   S3_BUCKET=$BUCKET_NAME"
echo "   AWS_REGION=$AWS_REGION"
echo ""
echo "2. Setup OpenSearch Serverless (manual):"
echo "   https://console.aws.amazon.com/aos/home?region=us-east-1#opensearch/collections"
echo ""
echo "3. Deploy CDK infrastructure:"
echo "   cd infrastructure && cdk deploy"
echo ""
echo -e "${GREEN}AWS setup automation complete!${NC}"