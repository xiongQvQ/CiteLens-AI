#!/bin/bash

# CiteLens AI - Prerequisites Checker
# Verifies all required tools are installed and configured

set +e  # Don't exit on error

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo ""
echo "=========================================="
echo "CiteLens AI - Prerequisites Checker"
echo "=========================================="
echo ""

# Track results
ERRORS=0
WARNINGS=0

# Function to check command
check_command() {
    local cmd=$1
    local name=$2
    local min_version=$3

    if command -v "$cmd" &> /dev/null; then
        local version=$($cmd --version 2>&1 | head -n 1)
        echo -e "${GREEN}✅ $name: ${NC}$version"
        return 0
    else
        echo -e "${RED}❌ $name: Not installed${NC}"
        ERRORS=$((ERRORS + 1))
        return 1
    fi
}

# Check AWS CLI
echo "1. Checking AWS CLI..."
if check_command "aws" "AWS CLI"; then
    # Check AWS credentials
    echo "   Checking AWS credentials..."
    if aws sts get-caller-identity &> /dev/null; then
        ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text 2>/dev/null)
        REGION=$(aws configure get region 2>/dev/null || echo "not-set")
        echo -e "   ${GREEN}✅ AWS Credentials configured${NC}"
        echo -e "   ${BLUE}   Account ID: $ACCOUNT_ID${NC}"
        echo -e "   ${BLUE}   Region: $REGION${NC}"

        # Check Bedrock access
        echo "   Checking Bedrock access..."
        if aws bedrock list-foundation-models --region "$REGION" &> /dev/null 2>&1; then
            CLAUDE_AVAILABLE=$(aws bedrock list-foundation-models --region "$REGION" --by-provider anthropic 2>/dev/null | grep -c "claude-3-5-sonnet" || echo "0")
            if [ "$CLAUDE_AVAILABLE" -gt 0 ]; then
                echo -e "   ${GREEN}✅ Bedrock Claude 3.5 Sonnet access verified${NC}"
            else
                echo -e "   ${YELLOW}⚠️  Bedrock access available but Claude 3.5 Sonnet not found${NC}"
                echo -e "   ${YELLOW}   Request model access: https://console.aws.amazon.com/bedrock/home?region=$REGION#/modelaccess${NC}"
                WARNINGS=$((WARNINGS + 1))
            fi
        else
            echo -e "   ${YELLOW}⚠️  Cannot verify Bedrock access (may not have permissions or quota issues)${NC}"
            WARNINGS=$((WARNINGS + 1))
        fi
    else
        echo -e "   ${RED}❌ AWS Credentials not configured or invalid${NC}"
        echo -e "   ${YELLOW}   Run: aws configure${NC}"
        ERRORS=$((ERRORS + 1))
    fi
else
    echo -e "   ${RED}   Install AWS CLI: https://aws.amazon.com/cli/${NC}"
fi
echo ""

# Check Python
echo "2. Checking Python..."
if command -v python3.11 &> /dev/null; then
    PY_VERSION=$(python3.11 --version 2>&1)
    echo -e "${GREEN}✅ Python: ${NC}$PY_VERSION"

    # Check pip
    if python3.11 -m pip --version &> /dev/null; then
        PIP_VERSION=$(python3.11 -m pip --version 2>&1 | head -n 1)
        echo -e "   ${GREEN}✅ pip: ${NC}$PIP_VERSION"
    else
        echo -e "   ${RED}❌ pip not available for Python 3.11${NC}"
        ERRORS=$((ERRORS + 1))
    fi
else
    echo -e "${RED}❌ Python 3.11: Not installed${NC}"
    echo -e "   ${YELLOW}   Install: brew install python@3.11 (macOS)${NC}"
    ERRORS=$((ERRORS + 1))
fi
echo ""

# Check Node.js
echo "3. Checking Node.js..."
if check_command "node" "Node.js"; then
    NODE_VERSION=$(node --version | sed 's/v//' | cut -d. -f1)
    if [ "$NODE_VERSION" -ge 18 ]; then
        echo -e "   ${GREEN}✅ Node.js version is sufficient (≥18)${NC}"
    else
        echo -e "   ${YELLOW}⚠️  Node.js version <18 detected, upgrade recommended${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi

    # Check npm
    if command -v npm &> /dev/null; then
        NPM_VERSION=$(npm --version 2>&1)
        echo -e "   ${GREEN}✅ npm: ${NC}v$NPM_VERSION"
    else
        echo -e "   ${RED}❌ npm not found${NC}"
        ERRORS=$((ERRORS + 1))
    fi
else
    echo -e "   ${RED}   Install Node.js: https://nodejs.org/${NC}"
fi
echo ""

# Check Git
echo "4. Checking Git..."
check_command "git" "Git"
echo ""

# Check AWS CDK
echo "5. Checking AWS CDK..."
if command -v cdk &> /dev/null; then
    CDK_VERSION=$(cdk --version 2>&1)
    echo -e "${GREEN}✅ AWS CDK: ${NC}$CDK_VERSION"
else
    echo -e "${YELLOW}⚠️  AWS CDK not installed${NC}"
    echo -e "   ${BLUE}   Install: npm install -g aws-cdk${NC}"
    WARNINGS=$((WARNINGS + 1))
fi
echo ""

# Check virtual environment
echo "6. Checking Python Virtual Environment..."
if [ -d "venv" ]; then
    echo -e "${GREEN}✅ Virtual environment exists at ./venv${NC}"

    # Check if activated
    if [[ "$VIRTUAL_ENV" != "" ]]; then
        echo -e "   ${GREEN}✅ Virtual environment is activated${NC}"
    else
        echo -e "   ${YELLOW}⚠️  Virtual environment not activated${NC}"
        echo -e "   ${BLUE}   Run: source venv/bin/activate${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi

    # Check if requirements installed
    if [ -f "venv/lib/python3.11/site-packages/boto3/__init__.py" ]; then
        echo -e "   ${GREEN}✅ Requirements appear to be installed${NC}"
    else
        echo -e "   ${YELLOW}⚠️  Requirements may not be installed${NC}"
        echo -e "   ${BLUE}   Run: pip install -r requirements.txt${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi
else
    echo -e "${YELLOW}⚠️  Virtual environment not created${NC}"
    echo -e "   ${BLUE}   Run: python3.11 -m venv venv${NC}"
    WARNINGS=$((WARNINGS + 1))
fi
echo ""

# Check .env file
echo "7. Checking Environment Configuration..."
if [ -f ".env" ]; then
    echo -e "${GREEN}✅ .env file exists${NC}"

    # Check required variables
    if grep -q "AWS_ACCOUNT_ID" .env && grep -q "S3_BUCKET" .env && grep -q "AWS_REGION" .env; then
        echo -e "   ${GREEN}✅ Required variables appear to be set${NC}"
    else
        echo -e "   ${YELLOW}⚠️  Some required variables may be missing${NC}"
        echo -e "   ${BLUE}   Check: AWS_ACCOUNT_ID, S3_BUCKET, AWS_REGION${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi
else
    echo -e "${YELLOW}⚠️  .env file not found${NC}"
    echo -e "   ${BLUE}   Run: cp .env.example .env${NC}"
    echo -e "   ${BLUE}   Then edit .env with your values${NC}"
    WARNINGS=$((WARNINGS + 1))
fi
echo ""

# Summary
echo "=========================================="
echo "Summary"
echo "=========================================="
echo ""

if [ $ERRORS -eq 0 ] && [ $WARNINGS -eq 0 ]; then
    echo -e "${GREEN}🎉 All prerequisites met! Ready to proceed.${NC}"
    echo ""
    echo "Next steps:"
    echo "1. Run: ./scripts/setup_aws.sh"
    echo "2. Setup OpenSearch Serverless (manual)"
    echo "3. Deploy: cd infrastructure && cdk deploy"
elif [ $ERRORS -eq 0 ]; then
    echo -e "${YELLOW}⚠️  $WARNINGS warning(s) found. Review above for details.${NC}"
    echo ""
    echo "You can proceed, but some features may not work correctly."
else
    echo -e "${RED}❌ $ERRORS error(s) and $WARNINGS warning(s) found.${NC}"
    echo ""
    echo "Please install missing tools before proceeding."
    echo "See SETUP_PREREQUISITES.md for installation instructions."
fi

echo ""
echo "For detailed setup instructions, see:"
echo "  - SETUP_PREREQUISITES.md (tool installation)"
echo "  - README.md (full setup guide)"
echo "  - QUICKSTART.md (fast-track deployment)"
echo ""

exit $ERRORS