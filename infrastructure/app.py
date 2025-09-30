#!/usr/bin/env python3
"""
CiteLens AI - AWS CDK Infrastructure Entry Point
"""
import os
from aws_cdk import App, Environment
from cdk_stack import CiteLensStack

app = App()

# Get AWS account and region from environment or use defaults
account = os.environ.get('CDK_DEFAULT_ACCOUNT')
region = os.environ.get('CDK_DEFAULT_REGION', 'us-east-1')

env = Environment(account=account, region=region)

CiteLensStack(
    app,
    "CiteLensStack",
    env=env,
    description="CiteLens AI - AI Visibility Optimization Platform"
)

app.synth()