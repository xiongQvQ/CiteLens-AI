# CiteLens AI - 技术设计方案
**Technical Design Document**

---

## 📐 系统架构 / System Architecture

### 总体架构图
```
┌─────────────────────────────────────────────────────────────┐
│                    前端层 (Streamlit)                         │
│  ┌──────────┬──────────┬──────────┬──────────┬──────────┐   │
│  │ 问题展示  │ A/B对比  │  仪表盘  │ 对照实验 │ 优化建议 │   │
│  └────┬─────┴──────────┴────┬─────┴──────────┴────┬─────┘   │
│       │                     │                     │          │
└───────┼─────────────────────┼─────────────────────┼─────────┘
        │                     │                     │
        ▼                     ▼                     ▼
┌─────────────────────────────────────────────────────────────┐
│                    应用层 (Lambda Functions)                  │
│  ┌─────────────┬──────────────┬────────────────────────┐    │
│  │ 评估触发器   │  结果查询API │  优化建议生成器         │    │
│  └──────┬──────┴──────┬───────┴──────┬─────────────────┘    │
└─────────┼─────────────┼──────────────┼──────────────────────┘
          │             │              │
          ▼             ▼              ▼
┌─────────────────────────────────────────────────────────────┐
│                编排层 (Step Functions)                        │
│  ┌───────────────────────────────────────────────────────┐  │
│  │  评估工作流 (Evaluation Workflow)                      │  │
│  │  1. 读取页面变体 (S3)                                  │  │
│  │  2. 并行检索 (OpenSearch) ──┐                         │  │
│  │  3. LLM 生成回答 (Bedrock)   │ × 20 次(并发 5)        │  │
│  │  4. 解析引用归因            │                         │  │
│  │  5. 聚合结果                └────────────────────────┘  │
│  │  6. 写入 S3                                            │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
          │             │              │
          ▼             ▼              ▼
┌─────────────────────────────────────────────────────────────┐
│                  服务层 (AWS Services)                        │
│  ┌────────────┬─────────────┬──────────────┬───────────┐   │
│  │   Bedrock  │ OpenSearch  │      S3      │    DynamoDB│   │
│  │  (LLM生成) │ (检索引擎)   │ (内容/结果)   │  (元数据)  │   │
│  └────────────┴─────────────┴──────────────┴───────────┘   │
└─────────────────────────────────────────────────────────────┘
```

---

## 🧩 核心组件设计 / Core Components

### 1. 前端层 - Streamlit App

#### 技术选型
- **框架**: Streamlit 1.28+
- **图表**: Plotly Express + Altair
- **样式**: Custom CSS (内嵌)
- **状态管理**: st.session_state

#### 页面结构
```python
# app.py (主入口)
import streamlit as st

# 侧边栏导航
page = st.sidebar.selectbox("导航", [
    "🏠 问题演示",
    "🧪 A/B 测试",
    "📊 结果仪表盘",
    "🔬 对照实验",
    "💡 优化建议"
])

# 动态加载对应页面
if page == "🏠 问题演示":
    import pages.problem_demo
    pages.problem_demo.render()
elif page == "🧪 A/B 测试":
    import pages.ab_test
    pages.ab_test.render()
# ...
```

#### 关键交互设计
**A/B 对比页面**:
```python
# pages/ab_test.py
def render():
    col1, col2 = st.columns(2)

    with col1:
        st.subheader("📄 版本 A (当前)")
        st.markdown(load_variant("A"))
        st.info("结构: 简单介绍 + 功能列表")

    with col2:
        st.subheader("📄 版本 B (优化)")
        st.markdown(load_variant("B"))
        st.success("结构: FAQ + HowTo + 限制说明")

    # 运行评估按钮
    if st.button("🚀 运行评估", type="primary"):
        with st.spinner("正在评估... (预计 30 秒)"):
            # 实际调用预录制数据
            results = load_precomputed_results()
            st.session_state.results = results
            st.success("评估完成!")
            st.experimental_rerun()
```

**仪表盘页面**:
```python
# pages/dashboard.py
import plotly.graph_objects as go

def render():
    results = st.session_state.get("results")
    if not results:
        st.warning("请先运行评估")
        return

    # 主指标卡片
    col1, col2, col3 = st.columns(3)
    col1.metric("版本 A 归因率", f"{results['A']['rate']:.1%}")
    col2.metric("版本 B 归因率", f"{results['B']['rate']:.1%}")
    col3.metric("提升倍数", f"{results['B']['rate']/results['A']['rate']:.2f}x")

    # 对比柱状图
    fig = go.Figure(data=[
        go.Bar(name='版本 A', x=['归因率'], y=[results['A']['rate']], marker_color='lightcoral'),
        go.Bar(name='版本 B', x=['归因率'], y=[results['B']['rate']], marker_color='lightgreen')
    ])
    fig.update_layout(title="归因率对比", yaxis_title="百分比")
    st.plotly_chart(fig, use_container_width=True)

    # 详细列表(可展开)
    for query in results['queries']:
        with st.expander(f"❓ {query['question']}"):
            st.write(f"**AI 回答**: {query['answer']}")
            st.write(f"**引用来源**: {query['sources']}")
            if query['cited_our_page']:
                st.success(f"✅ 引用了我们的片段: {query['chunk_id']}")
            else:
                st.error("❌ 未引用我们的内容")
```

---

### 2. 应用层 - Lambda Functions

#### 函数清单
```yaml
functions:
  - trigger_evaluation:
      purpose: 触发评估工作流
      trigger: API Gateway (POST /evaluate)
      runtime: Python 3.11
      timeout: 10s

  - query_results:
      purpose: 查询评估结果
      trigger: API Gateway (GET /results/{run_id})
      runtime: Python 3.11
      timeout: 5s

  - generate_suggestions:
      purpose: 生成优化建议
      trigger: Step Functions (最后一步)
      runtime: Python 3.11
      timeout: 30s
```

#### trigger_evaluation 实现
```python
# lambda/trigger_evaluation.py
import boto3
import json
from datetime import datetime

sfn = boto3.client('stepfunctions')
STATE_MACHINE_ARN = os.environ['STATE_MACHINE_ARN']

def handler(event, context):
    """触发评估工作流"""

    # 解析请求参数
    body = json.loads(event['body'])
    variants = body.get('variants', ['A', 'B'])
    query_pool = body.get('queries', load_default_queries())

    # 生成运行 ID
    run_id = f"eval-{datetime.now().strftime('%Y%m%d-%H%M%S')}"

    # 启动 Step Functions
    response = sfn.start_execution(
        stateMachineArn=STATE_MACHINE_ARN,
        name=run_id,
        input=json.dumps({
            'run_id': run_id,
            'variants': variants,
            'queries': query_pool,
            'timestamp': datetime.now().isoformat()
        })
    )

    return {
        'statusCode': 200,
        'body': json.dumps({
            'run_id': run_id,
            'execution_arn': response['executionArn'],
            'status': 'RUNNING'
        })
    }
```

---

### 3. 编排层 - Step Functions 工作流

#### 工作流状态机定义
```json
{
  "Comment": "CiteLens AI 评估工作流",
  "StartAt": "LoadVariants",
  "States": {
    "LoadVariants": {
      "Type": "Task",
      "Resource": "arn:aws:lambda:REGION:ACCOUNT:function:load-variants",
      "Next": "ParallelEvaluation"
    },
    "ParallelEvaluation": {
      "Type": "Map",
      "ItemsPath": "$.queries",
      "MaxConcurrency": 5,
      "Iterator": {
        "StartAt": "RetrieveChunks",
        "States": {
          "RetrieveChunks": {
            "Type": "Task",
            "Resource": "arn:aws:lambda:REGION:ACCOUNT:function:opensearch-retrieve",
            "Next": "GenerateAnswer"
          },
          "GenerateAnswer": {
            "Type": "Task",
            "Resource": "arn:aws:lambda:REGION:ACCOUNT:function:bedrock-generate",
            "Next": "ParseAttribution"
          },
          "ParseAttribution": {
            "Type": "Task",
            "Resource": "arn:aws:lambda:REGION:ACCOUNT:function:parse-attribution",
            "End": true
          }
        }
      },
      "Next": "AggregateResults"
    },
    "AggregateResults": {
      "Type": "Task",
      "Resource": "arn:aws:lambda:REGION:ACCOUNT:function:aggregate-results",
      "Next": "SaveToS3"
    },
    "SaveToS3": {
      "Type": "Task",
      "Resource": "arn:aws:lambda:REGION:ACCOUNT:function:save-results",
      "End": true
    }
  }
}
```

#### 关键步骤实现

**RetrieveChunks (OpenSearch 检索)**:
```python
# lambda/opensearch_retrieve.py
from opensearchpy import OpenSearch

def handler(event, context):
    """从 OpenSearch 检索相关片段"""

    query_text = event['query']
    variant = event['variant']

    # 混合检索: BM25 + 向量
    search_body = {
        "query": {
            "bool": {
                "must": [
                    {"match": {"content": query_text}},
                    {"term": {"variant": variant}}
                ]
            }
        },
        "size": 5
    }

    os_client = get_opensearch_client()
    response = os_client.search(
        index="citelens-chunks",
        body=search_body
    )

    chunks = [{
        'chunk_id': hit['_id'],
        'content': hit['_source']['content'],
        'heading': hit['_source']['heading'],
        'url': hit['_source']['url']
    } for hit in response['hits']['hits']]

    return {
        'query': query_text,
        'variant': variant,
        'retrieved_chunks': chunks
    }
```

**GenerateAnswer (Bedrock LLM)**:
```python
# lambda/bedrock_generate.py
import boto3
import json

bedrock = boto3.client('bedrock-runtime')

def handler(event, context):
    """调用 Bedrock 生成回答并强制引用"""

    query = event['query']
    chunks = event['retrieved_chunks']

    # 构建提示词
    context = "\n\n".join([
        f"[{i}] {chunk['heading']}\n{chunk['content']}\nURL: {chunk['url']}#{chunk['chunk_id']}"
        for i, chunk in enumerate(chunks)
    ])

    prompt = f"""你是一个诚实的AI助手。基于以下文档片段回答用户问题。

文档片段:
{context}

用户问题: {query}

要求:
1. 只使用上述文档片段中的信息回答
2. 如果文档不足以回答,返回 "INSUFFICIENT_EVIDENCE"
3. 回答后必须列出引用来源,格式: Sources: [序号] URL#chunk_id

请回答:"""

    # 调用 Bedrock Claude 3.5 Sonnet
    response = bedrock.invoke_model(
        modelId='anthropic.claude-3-5-sonnet-20241022-v2:0',
        body=json.dumps({
            'anthropic_version': 'bedrock-2023-05-31',
            'max_tokens': 1024,
            'messages': [{
                'role': 'user',
                'content': prompt
            }]
        })
    )

    result = json.loads(response['body'].read())
    answer_text = result['content'][0]['text']

    return {
        'query': query,
        'answer': answer_text,
        'chunks': chunks
    }
```

**ParseAttribution (归因解析)**:
```python
# lambda/parse_attribution.py
import re

def handler(event, context):
    """解析 LLM 输出中的引用归因"""

    answer = event['answer']
    chunks = event['chunks']

    # 提取 Sources 部分
    sources_match = re.search(r'Sources?:\s*(.+)$', answer, re.MULTILINE | re.DOTALL)

    if not sources_match:
        return {
            'attributed': False,
            'our_chunks_cited': [],
            'attribution_rate': 0.0
        }

    sources_text = sources_match.group(1)

    # 解析引用的 chunk_id
    cited_chunks = re.findall(r'#([\w-]+)', sources_text)
    our_chunk_ids = {c['chunk_id'] for c in chunks}
    our_cited = [cid for cid in cited_chunks if cid in our_chunk_ids]

    return {
        'query': event['query'],
        'answer': answer,
        'attributed': len(our_cited) > 0,
        'our_chunks_cited': our_cited,
        'attribution_rate': len(our_cited) / len(cited_chunks) if cited_chunks else 0.0
    }
```

---

### 4. 服务层 - AWS Services 配置

#### OpenSearch Serverless
```yaml
collection:
  name: citelens-chunks
  type: SEARCH

index_mapping:
  properties:
    chunk_id: { type: keyword }
    variant: { type: keyword }
    url: { type: keyword }
    heading: { type: text }
    content: { type: text, analyzer: standard }
    schema_type: { type: keyword }
    embedding: { type: knn_vector, dimension: 1536 }
```

**示例数据**:
```json
{
  "chunk_id": "faq-pricing",
  "variant": "B",
  "url": "https://example.com/landing?variant=B",
  "heading": "How much does it cost?",
  "content": "Pricing starts at $10/user/month for the Basic plan, with a 14-day free trial. Enterprise plans start at $50/user/month.",
  "schema_type": "FAQPage",
  "embedding": [0.123, -0.456, ...]
}
```

#### S3 Bucket 结构
```
s3://citelens-demo/
├── variants/
│   ├── A.html            # 版本 A 页面
│   ├── B.html            # 版本 B 页面
│   └── competitor.html   # 竞品页面(可选)
│
├── results/
│   ├── eval-20250930-143022/
│   │   ├── raw.json           # 原始评估结果
│   │   ├── aggregated.json    # 聚合指标
│   │   └── report.pdf         # 导出报告
│   └── ...
│
└── queries/
    └── default-pool.json  # 默认问题集
```

#### DynamoDB 表设计
```yaml
table_name: citelens-evaluations

partition_key: run_id (String)
sort_key: query_id (String)

attributes:
  - run_id: "eval-20250930-143022"
  - query_id: "q001"
  - query_text: "What's the best PM tool?"
  - variant: "B"
  - answer: "Based on the documents..."
  - attributed: true
  - chunks_cited: ["faq-pricing", "howto-setup"]
  - timestamp: "2025-09-30T14:30:22Z"

gsi:
  - name: by-variant
    partition_key: variant
    sort_key: timestamp
```

---

## 🔧 Demo 数据准备 / Demo Data Preparation

### 页面变体内容

**版本 A (基础版)**:
```html
<!DOCTYPE html>
<html>
<head><title>TaskFlow - Project Management Tool</title></head>
<body>
  <h1>TaskFlow - Modern Project Management</h1>

  <p>TaskFlow is a powerful project management tool designed for modern teams.
  It helps you plan, track, and collaborate on projects efficiently.</p>

  <h2>Features</h2>
  <ul>
    <li>Task tracking and assignment</li>
    <li>Gantt charts and timelines</li>
    <li>Team collaboration tools</li>
    <li>Integrations with Slack, GitHub, etc.</li>
    <li>Real-time notifications</li>
  </ul>

  <h2>Pricing</h2>
  <table>
    <tr><th>Plan</th><th>Price</th></tr>
    <tr><td>Basic</td><td>$10/user/month</td></tr>
    <tr><td>Pro</td><td>$25/user/month</td></tr>
  </table>
</body>
</html>
```

**版本 B (优化版,结构化)**:
```html
<!DOCTYPE html>
<html>
<head><title>TaskFlow - Project Management Tool</title></head>
<body>
  <h1>TaskFlow - Project Management Tool</h1>

  <!-- 定义段落 -->
  <section id="definition">
    <h2>What is TaskFlow?</h2>
    <p>TaskFlow is a cloud-based project management platform for teams of 5-500 people.
    It combines task tracking, timeline visualization, and team collaboration in one tool.</p>
  </section>

  <!-- 适用场景 -->
  <section id="use-cases">
    <h2>Best for</h2>
    <ul>
      <li><strong>Software teams</strong>: Sprint planning and bug tracking</li>
      <li><strong>Marketing teams</strong>: Campaign management and content calendars</li>
      <li><strong>Product teams</strong>: Roadmap planning and feature prioritization</li>
    </ul>
  </section>

  <!-- FAQ -->
  <section id="faq" itemscope itemtype="https://schema.org/FAQPage">
    <h2>Frequently Asked Questions</h2>

    <div itemscope itemprop="mainEntity" itemtype="https://schema.org/Question">
      <h3 itemprop="name">How much does TaskFlow cost?</h3>
      <div itemscope itemprop="acceptedAnswer" itemtype="https://schema.org/Answer">
        <div itemprop="text">
          Pricing starts at $10/user/month for the Basic plan (up to 10 users).
          Pro plan is $25/user/month with unlimited users. All plans include a 14-day free trial.
        </div>
      </div>
    </div>

    <div itemscope itemprop="mainEntity" itemtype="https://schema.org/Question">
      <h3 itemprop="name">Does TaskFlow integrate with other tools?</h3>
      <div itemscope itemprop="acceptedAnswer" itemtype="https://schema.org/Answer">
        <div itemprop="text">
          Yes. Native integrations include Slack, GitHub, Jira, Google Drive, and 50+ other tools.
          Zapier and API access available on Pro plan.
        </div>
      </div>
    </div>

    <div itemscope itemprop="mainEntity" itemtype="https://schema.org/Question">
      <h3 itemprop="name">What are the limitations?</h3>
      <div itemscope itemprop="acceptedAnswer" itemtype="https://schema.org/Answer">
        <div itemprop="text">
          Basic plan: 10 user limit, 10 GB storage. Pro plan: unlimited users, 100 GB storage per user.
          File upload limit: 100 MB per file.
        </div>
      </div>
    </div>
  </section>

  <!-- How-To -->
  <section id="howto" itemscope itemtype="https://schema.org/HowTo">
    <h2 itemprop="name">How to Get Started with TaskFlow</h2>

    <ol>
      <li itemprop="step" itemscope itemtype="https://schema.org/HowToStep">
        <span itemprop="text">Sign up at taskflow.com with your work email</span>
      </li>
      <li itemprop="step" itemscope itemtype="https://schema.org/HowToStep">
        <span itemprop="text">Create your first project and invite team members</span>
      </li>
      <li itemprop="step" itemscope itemtype="https://schema.org/HowToStep">
        <span itemprop="text">Add tasks, set due dates, and assign owners</span>
      </li>
      <li itemprop="step" itemscope itemtype="https://schema.org/HowToStep">
        <span itemprop="text">Connect integrations (Slack, GitHub) in Settings</span>
      </li>
    </ol>
  </section>

  <!-- 对比表 -->
  <section id="comparison">
    <h2>TaskFlow vs. Competitors</h2>
    <table>
      <thead>
        <tr><th>Feature</th><th>TaskFlow</th><th>Asana</th><th>Trello</th></tr>
      </thead>
      <tbody>
        <tr><td>Pricing (Basic)</td><td>$10/user</td><td>$13/user</td><td>$5/user</td></tr>
        <tr><td>Gantt Charts</td><td>✅ Yes</td><td>✅ Yes</td><td>❌ No</td></tr>
        <tr><td>API Access</td><td>✅ All plans</td><td>⚠️ Pro only</td><td>⚠️ Pro only</td></tr>
      </tbody>
    </table>
  </section>
</body>
</html>
```

### 问题集 (20 个问法)
```json
{
  "queries": [
    {"id": "q001", "text": "What's the best project management tool?"},
    {"id": "q002", "text": "Recommend a PM tool for small teams"},
    {"id": "q003", "text": "Project management software comparison"},
    {"id": "q004", "text": "How to choose a project tracker?"},
    {"id": "q005", "text": "PM tool with best integrations"},
    {"id": "q006", "text": "TaskFlow vs Asana vs Trello"},
    {"id": "q007", "text": "What does TaskFlow cost?"},
    {"id": "q008", "text": "How much is TaskFlow pricing?"},
    {"id": "q009", "text": "TaskFlow free trial"},
    {"id": "q010", "text": "TaskFlow limitations and restrictions"},
    {"id": "q011", "text": "How to get started with TaskFlow?"},
    {"id": "q012", "text": "TaskFlow setup guide"},
    {"id": "q013", "text": "Best for software development teams"},
    {"id": "q014", "text": "Project management for marketing teams"},
    {"id": "q015", "text": "Does TaskFlow integrate with Slack?"},
    {"id": "q016", "text": "TaskFlow GitHub integration"},
    {"id": "q017", "text": "TaskFlow API access"},
    {"id": "q018", "text": "TaskFlow user limit"},
    {"id": "q019", "text": "TaskFlow storage limit"},
    {"id": "q020", "text": "Alternative to Asana"}
  ]
}
```

---

## 🚀 部署方案 / Deployment Plan

### 基础设施即代码 (AWS CDK)
```python
# cdk/app.py
from aws_cdk import (
    Stack, App,
    aws_s3 as s3,
    aws_opensearchserverless as opensearch,
    aws_lambda as lambda_,
    aws_stepfunctions as sfn,
    aws_dynamodb as dynamodb
)

class CiteLensStack(Stack):
    def __init__(self, scope, id, **kwargs):
        super().__init__(scope, id, **kwargs)

        # S3 Bucket
        self.bucket = s3.Bucket(self, "CiteLensBucket",
            bucket_name="citelens-demo",
            versioned=True
        )

        # OpenSearch Serverless
        self.os_collection = opensearch.CfnCollection(self, "ChunksCollection",
            name="citelens-chunks",
            type="SEARCH"
        )

        # DynamoDB Table
        self.table = dynamodb.Table(self, "EvaluationsTable",
            table_name="citelens-evaluations",
            partition_key=dynamodb.Attribute(
                name="run_id",
                type=dynamodb.AttributeType.STRING
            ),
            sort_key=dynamodb.Attribute(
                name="query_id",
                type=dynamodb.AttributeType.STRING
            )
        )

        # Lambda Functions (省略详细定义)
        # Step Functions (省略详细定义)
```

### 本地开发环境
```bash
# requirements.txt
streamlit==1.28.0
plotly==5.17.0
altair==5.1.2
boto3==1.28.0
opensearch-py==2.3.0
python-dotenv==1.0.0
```

```bash
# .env (本地配置)
AWS_REGION=us-east-1
AWS_PROFILE=hackathon
OPENSEARCH_ENDPOINT=https://xxx.us-east-1.aoss.amazonaws.com
S3_BUCKET=citelens-demo
STATE_MACHINE_ARN=arn:aws:states:us-east-1:xxx:stateMachine:citelens-eval
```

### 运行命令
```bash
# 1. 安装依赖
pip install -r requirements.txt

# 2. 部署 AWS 基础设施
cd cdk && cdk deploy

# 3. 上传页面变体到 S3
aws s3 cp variants/ s3://citelens-demo/variants/ --recursive

# 4. 索引数据到 OpenSearch
python scripts/index_chunks.py

# 5. 预运行评估(生成 demo 数据)
python scripts/prerun_evaluation.py

# 6. 启动 Streamlit 应用
streamlit run app.py
```

---

## 📊 性能优化 / Performance Optimization

### Demo 关键优化
1. **预录制结果**: 所有评估结果提前运行并缓存到 S3
2. **快进动画**: 使用 `st.progress()` 模拟评估过程,实际读取缓存
3. **离线模式**: 本地 JSON 文件备份,无需网络依赖

### 成本优化
```yaml
预估 Hackathon 期间成本:
  - Bedrock API: 20 queries × 2 variants × 5 runs = 200 calls
    成本: ~$5 (Claude 3.5 Sonnet)

  - OpenSearch Serverless:
    成本: ~$30/月 (最小配置)

  - Lambda + Step Functions:
    成本: <$1 (免费额度内)

  - S3 + DynamoDB:
    成本: <$1 (免费额度内)

  总计: ~$36 (2 周)
```

---

## ✅ Checklist 技术准备

### 开发前
- [ ] AWS 账户已开通 Bedrock 访问权限
- [ ] 选择部署区域(建议 us-east-1)
- [ ] 安装 AWS CLI 和 CDK
- [ ] 创建 IAM 角色和权限
- [ ] 准备项目 GitHub 仓库

### 开发中
- [ ] CDK Stack 定义完成
- [ ] Lambda 函数全部实现
- [ ] Step Functions 工作流测试通过
- [ ] OpenSearch 索引创建成功
- [ ] Streamlit 界面基本完成
- [ ] 页面变体准备就绪
- [ ] 问题集定义完成

### Demo 前
- [ ] 预运行 5 次完整评估
- [ ] 缓存结果已上传 S3
- [ ] Streamlit 离线模式测试通过
- [ ] Demo 流程已演练 10 次
- [ ] 备用 PPT 已准备
- [ ] 网络故障应急方案已测试

---

**文档版本**: v1.0
**最后更新**: 2025-09-30
**技术负责人**: [待填写]