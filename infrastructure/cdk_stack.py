"""
CiteLens AI - AWS CDK Stack Definition
Infrastructure for AI Visibility Optimization Platform
"""
from aws_cdk import (
    Stack,
    Duration,
    aws_s3 as s3,
    aws_iam as iam,
    aws_lambda as lambda_,
    aws_stepfunctions as sfn,
    aws_stepfunctions_tasks as tasks,
    aws_dynamodb as dynamodb,
    aws_logs as logs,
    RemovalPolicy,
    CfnOutput
)
from constructs import Construct


class CiteLensStack(Stack):
    """
    Main CDK stack for CiteLens AI platform

    Creates:
    - S3 bucket for page variants and results
    - IAM roles for Lambda execution
    - 6 Lambda functions
    - Step Functions state machine
    - DynamoDB table (optional)
    - CloudWatch log groups
    """

    def __init__(self, scope: Construct, construct_id: str, **kwargs) -> None:
        super().__init__(scope, construct_id, **kwargs)

        # ========================
        # S3 Bucket
        # ========================
        self.bucket = s3.Bucket(
            self,
            "CiteLensBucket",
            bucket_name=f"citelens-demo-{self.account}",
            versioned=True,
            encryption=s3.BucketEncryption.S3_MANAGED,
            removal_policy=RemovalPolicy.RETAIN,
            auto_delete_objects=False,
            lifecycle_rules=[
                s3.LifecycleRule(
                    id="DeleteOldResults",
                    prefix="results/",
                    expiration=Duration.days(30)
                )
            ]
        )

        # ========================
        # IAM Role for Lambda
        # ========================
        self.lambda_role = iam.Role(
            self,
            "LambdaExecutionRole",
            assumed_by=iam.ServicePrincipal("lambda.amazonaws.com"),
            managed_policies=[
                iam.ManagedPolicy.from_aws_managed_policy_name(
                    "service-role/AWSLambdaBasicExecutionRole"
                )
            ]
        )

        # Grant S3 permissions
        self.bucket.grant_read_write(self.lambda_role)

        # Grant Bedrock permissions
        self.lambda_role.add_to_policy(
            iam.PolicyStatement(
                effect=iam.Effect.ALLOW,
                actions=[
                    "bedrock:InvokeModel",
                    "bedrock:InvokeModelWithResponseStream"
                ],
                resources=[
                    f"arn:aws:bedrock:{self.region}::foundation-model/anthropic.claude-3-5-sonnet-20241022-v2:0"
                ]
            )
        )

        # Grant OpenSearch Serverless permissions
        # Note: Data access policy must be configured separately in console
        self.lambda_role.add_to_policy(
            iam.PolicyStatement(
                effect=iam.Effect.ALLOW,
                actions=[
                    "aoss:APIAccessAll"
                ],
                resources=["*"]  # Will be restricted by data access policy
            )
        )

        # ========================
        # Lambda Functions
        # ========================

        # Common Lambda configuration
        common_lambda_config = {
            "runtime": lambda_.Runtime.PYTHON_3_11,
            "timeout": Duration.seconds(60),
            "memory_size": 512,
            "role": self.lambda_role,
            "environment": {
                "S3_BUCKET": self.bucket.bucket_name,
                "LOG_LEVEL": "INFO"
            }
        }

        # 1. Load Variants Lambda
        self.load_variants_fn = lambda_.Function(
            self,
            "LoadVariantsFunction",
            function_name="citelens-load-variants",
            code=lambda_.Code.from_asset("../lambda_functions"),
            handler="load_variants.handler",
            description="Load page variants from S3",
            **common_lambda_config
        )

        # 2. OpenSearch Retrieve Lambda
        self.retrieve_fn = lambda_.Function(
            self,
            "RetrieveFunction",
            function_name="citelens-opensearch-retrieve",
            code=lambda_.Code.from_asset("../lambda_functions"),
            handler="opensearch_retrieve.handler",
            description="Retrieve relevant chunks from OpenSearch",
            timeout=Duration.seconds(30),
            **{k: v for k, v in common_lambda_config.items() if k != 'timeout'}
        )

        # 3. Bedrock Generate Lambda
        self.generate_fn = lambda_.Function(
            self,
            "GenerateFunction",
            function_name="citelens-bedrock-generate",
            code=lambda_.Code.from_asset("../lambda_functions"),
            handler="bedrock_generate.handler",
            description="Generate answers with citations using Bedrock",
            timeout=Duration.seconds(90),
            **{k: v for k, v in common_lambda_config.items() if k != 'timeout'}
        )

        # 4. Parse Attribution Lambda
        self.parse_fn = lambda_.Function(
            self,
            "ParseFunction",
            function_name="citelens-parse-attribution",
            code=lambda_.Code.from_asset("../lambda_functions"),
            handler="parse_attribution.handler",
            description="Parse citations and calculate attribution",
            **common_lambda_config
        )

        # 5. Aggregate Results Lambda
        self.aggregate_fn = lambda_.Function(
            self,
            "AggregateFunction",
            function_name="citelens-aggregate-results",
            code=lambda_.Code.from_asset("../lambda_functions"),
            handler="aggregate_results.handler",
            description="Aggregate evaluation results",
            **common_lambda_config
        )

        # 6. Save Results Lambda
        self.save_fn = lambda_.Function(
            self,
            "SaveFunction",
            function_name="citelens-save-results",
            code=lambda_.Code.from_asset("../lambda_functions"),
            handler="save_results.handler",
            description="Save results to S3",
            **common_lambda_config
        )

        # ========================
        # DynamoDB Table (Optional)
        # ========================
        self.table = dynamodb.Table(
            self,
            "EvaluationsTable",
            table_name="citelens-evaluations",
            partition_key=dynamodb.Attribute(
                name="evaluation_id",
                type=dynamodb.AttributeType.STRING
            ),
            sort_key=dynamodb.Attribute(
                name="query_id",
                type=dynamodb.AttributeType.STRING
            ),
            billing_mode=dynamodb.BillingMode.PAY_PER_REQUEST,
            removal_policy=RemovalPolicy.RETAIN,
            point_in_time_recovery=True
        )

        # Grant DynamoDB permissions to save function
        self.table.grant_write_data(self.save_fn)

        # ========================
        # Step Functions State Machine
        # ========================
        self.create_state_machine()

        # ========================
        # Outputs
        # ========================
        CfnOutput(
            self,
            "BucketName",
            value=self.bucket.bucket_name,
            description="S3 bucket for page variants and results"
        )

        CfnOutput(
            self,
            "StateMachineArn",
            value=self.state_machine.state_machine_arn,
            description="Step Functions state machine ARN"
        )

        CfnOutput(
            self,
            "TableName",
            value=self.table.table_name,
            description="DynamoDB table for evaluations"
        )

    def create_state_machine(self):
        """
        Create Step Functions state machine for evaluation workflow

        Workflow:
        1. LoadVariants - Load page variants from S3
        2. ParallelEvaluation - Evaluate multiple queries in parallel
           a. Retrieve - Get relevant chunks from OpenSearch
           b. Generate - Generate answer with Bedrock
           c. Parse - Parse citations
        3. Aggregate - Aggregate results
        4. Save - Save to S3 and DynamoDB
        """

        # Step 1: Load Variants
        load_variants_task = tasks.LambdaInvoke(
            self,
            "LoadVariants",
            lambda_function=self.load_variants_fn,
            output_path="$.Payload"
        )

        # Step 2a: Retrieve chunks
        retrieve_task = tasks.LambdaInvoke(
            self,
            "Retrieve",
            lambda_function=self.retrieve_fn,
            output_path="$.Payload"
        )

        # Step 2b: Generate answer
        generate_task = tasks.LambdaInvoke(
            self,
            "Generate",
            lambda_function=self.generate_fn,
            output_path="$.Payload"
        )

        # Step 2c: Parse attribution
        parse_task = tasks.LambdaInvoke(
            self,
            "Parse",
            lambda_function=self.parse_fn,
            output_path="$.Payload"
        )

        # Chain: Retrieve → Generate → Parse
        query_chain = retrieve_task.next(generate_task).next(parse_task)

        # Step 2: Parallel evaluation (Map state)
        parallel_evaluation = sfn.Map(
            self,
            "ParallelEvaluation",
            items_path="$.queries",
            parameters={
                "query.$": "$$.Map.Item.Value",
                "variant.$": "$.variant",
                "opensearch_endpoint.$": "$.opensearch_endpoint"
            },
            max_concurrency=5,
            result_path="$.query_results"
        )
        parallel_evaluation.iterator(query_chain)

        # Step 3: Aggregate results
        aggregate_task = tasks.LambdaInvoke(
            self,
            "Aggregate",
            lambda_function=self.aggregate_fn,
            output_path="$.Payload"
        )

        # Step 4: Save results
        save_task = tasks.LambdaInvoke(
            self,
            "Save",
            lambda_function=self.save_fn,
            output_path="$.Payload"
        )

        # Define workflow
        definition = load_variants_task \
            .next(parallel_evaluation) \
            .next(aggregate_task) \
            .next(save_task)

        # Create state machine
        self.state_machine = sfn.StateMachine(
            self,
            "CiteLensStateMachine",
            state_machine_name="citelens-evaluation",
            definition=definition,
            timeout=Duration.minutes(10),
            logs=sfn.LogOptions(
                destination=logs.LogGroup(
                    self,
                    "StateMachineLogGroup",
                    log_group_name="/aws/stepfunctions/citelens-evaluation",
                    removal_policy=RemovalPolicy.DESTROY
                ),
                level=sfn.LogLevel.ALL
            )
        )

        # Grant state machine permission to invoke Lambda functions
        self.load_variants_fn.grant_invoke(self.state_machine)
        self.retrieve_fn.grant_invoke(self.state_machine)
        self.generate_fn.grant_invoke(self.state_machine)
        self.parse_fn.grant_invoke(self.state_machine)
        self.aggregate_fn.grant_invoke(self.state_machine)
        self.save_fn.grant_invoke(self.state_machine)