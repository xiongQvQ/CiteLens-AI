# CiteLens AI - Quick Start Guide

**⏱️ Time to Deploy**: 30-45 minutes (excluding Bedrock approval wait)

## Prerequisites Checklist

- [ ] Python 3.11+ installed
- [ ] AWS CLI v2 installed and configured
- [ ] Node.js 18+ installed (for CDK)
- [ ] AWS account with admin permissions
- [ ] Git installed

## 🚀 Fastest Path to Running Demo

### 1. Request Bedrock Access (Do First! ⚠️)

**This takes 1-24 hours - start here!**

```bash
# Open in browser:
open "https://console.aws.amazon.com/bedrock/home?region=us-east-1#/modelaccess"

# Steps:
# 1. Click "Manage model access"
# 2. Check "Claude 3.5 Sonnet" (anthropic.claude-3-5-sonnet-20241022-v2:0)
# 3. Click "Request model access"
# 4. Submit form (select "Hackathon/Research")
```

### 2. Clone and Setup

```bash
# Clone repo
git clone <repository-url>
cd aws_heckson

# Create virtual environment
python3.11 -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate

# Install dependencies
pip install --upgrade pip
pip install -r requirements.txt

# Install CDK globally
npm install -g aws-cdk
```

### 3. Automated AWS Setup

```bash
# Run automated setup script
./scripts/setup_aws.sh

# This creates:
# - S3 bucket (citelens-demo-ACCOUNT_ID)
# - IAM roles with proper permissions
# - Verification of Bedrock access
```

### 4. Configure Environment

```bash
# Copy template
cp .env.example .env

# Edit .env with output from setup script
nano .env  # Update AWS_ACCOUNT_ID, S3_BUCKET, AWS_REGION
```

### 5. Deploy Infrastructure

```bash
cd infrastructure

# Bootstrap CDK (first time only)
cdk bootstrap

# Deploy stack
cdk deploy

# Save the outputs (BUCKET_NAME, STATE_MACHINE_ARN, etc.)
```

### 6. Setup OpenSearch Serverless (Manual - 10 minutes)

**Required manual step via AWS Console**

```bash
# Open console
open "https://console.aws.amazon.com/aos/home?region=us-east-1#opensearch/collections"
```

**Configuration**:
- **Collection name**: `citelens-chunks`
- **Type**: Search
- **Deployment**: Serverless
- **Data Access Policy**: Add Lambda execution role
  ```json
  {
    "Principal": ["arn:aws:iam::ACCOUNT_ID:role/CiteLensLambdaExecutionRole"],
    "Permission": ["aoss:ReadDocument", "aoss:WriteDocument", "aoss:CreateIndex"]
  }
  ```
- **Network**: Public access
- **Wait**: 5-10 minutes for activation

**Save endpoint to .env**:
```bash
OPENSEARCH_ENDPOINT=https://xxx.us-east-1.aoss.amazonaws.com
```

### 7. Create Sample Data

```bash
cd ..  # Return to project root

# Create page variants
python scripts/create_variants.py

# Index into OpenSearch
python scripts/index_chunks.py

# Verify
python scripts/verify_index.py
```

### 8. Run Dashboard

```bash
# Start Streamlit
streamlit run streamlit_app/app.py

# Opens at http://localhost:8501
```

### 9. Trigger Evaluation

```bash
# Run evaluation
python scripts/trigger_evaluation.py --variant A

# Monitor in Step Functions console
open "https://console.aws.amazon.com/states/home?region=us-east-1#/statemachines"
```

---

## 🔧 Troubleshooting

### Bedrock Access Denied
**Problem**: `AccessDeniedException` when calling Bedrock

**Solution**:
```bash
# Check status
aws bedrock list-foundation-models --region us-east-1 | grep claude-3-5

# If pending, wait or use fallback model:
# anthropic.claude-3-sonnet-20240229-v1:0
```

### OpenSearch Connection Error
**Problem**: Cannot connect to OpenSearch

**Solution**:
- Wait 10 minutes after creating collection
- Verify data access policy includes Lambda role ARN
- Check network access policy allows public access
- Test: `aws opensearchserverless batch-get-collection --names citelens-chunks`

### CDK Deploy Fails
**Problem**: CDK deployment errors

**Solution**:
```bash
# Check credentials
aws sts get-caller-identity

# Re-bootstrap
cdk bootstrap aws://ACCOUNT_ID/us-east-1

# Check CloudFormation console for detailed errors
```

### Lambda Timeout
**Problem**: Lambda functions timing out

**Solution**:
- Reduce Step Functions concurrency (5 → 3)
- Increase Lambda timeout in CDK (60s → 90s)
- Check CloudWatch logs for details

---

## 📊 Expected Results

After completing all steps, you should have:

- ✅ 6 Lambda functions deployed
- ✅ Step Functions state machine active
- ✅ S3 bucket with sample page variants
- ✅ OpenSearch collection with indexed chunks
- ✅ Streamlit dashboard running locally
- ✅ First evaluation results (20 queries)

**Demo Results**:
- Version A attribution rate: ~12%
- Version B attribution rate: ~68%
- Improvement factor: 5.6x

---

## 🎯 Next Steps

1. **Customize Content**: Edit page variants in `data/variants/`
2. **Add Queries**: Expand query pool in `data/queries/`
3. **Run More Evaluations**: Test different content structures
4. **Polish Demo**: Prepare 3-minute presentation
5. **Record Video**: Capture demo for submission

---

## 📚 Full Documentation

For detailed information, see:
- [README.md](README.md) - Complete setup guide
- [TASK_LIST.md](TASK_LIST.md) - 14-day implementation plan
- [TECH_DESIGN.md](TECH_DESIGN.md) - Technical architecture
- [.claude/claude.md](.claude/claude.md) - Project context

---

## 💡 Pro Tips

1. **Start Bedrock approval immediately** - longest wait time
2. **Use setup script** - automates 80% of AWS configuration
3. **Pre-run evaluations** - cache results for demo (8-12 min processing)
4. **Test locally first** - validate before deploying
5. **Monitor costs** - stay within $36 budget (should be ~$20-30)

---

**Need Help?** Check [.claude/claude.md](.claude/claude.md) for common issues and solutions.

**Ready to Deploy?** Follow steps 1-9 above sequentially.