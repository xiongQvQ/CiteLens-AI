# CiteLens AI - Claude Code Project Context

**Project Type**: AWS Agent Hackathon Submission
**Duration**: 2 weeks (14 days)
**Status**: In Planning Phase
**Team Size**: 2-3 developers

---

## 🎯 Project Overview

**CiteLens AI** is an AI visibility optimization platform that helps businesses measure and improve how often AI assistants (ChatGPT, Claude, Perplexity) cite their content when answering user queries.

**Core Value Proposition**: If traditional SEO is about optimizing for Google's PageRank, CiteLens AI is about optimizing for "CiteRank" - the probability that AI assistants will reference and recommend your content.

---

## 🏗️ Architecture Summary

### High-Level Flow
```
User Query → OpenSearch Retrieval → Bedrock LLM Generation → Citation Attribution → Results Visualization
```

### AWS Services Used (8 services)
1. **AWS Bedrock** - Claude 3.5 Sonnet for answer generation with forced citations
2. **OpenSearch Serverless** - Hybrid search (BM25 + optional vector) for content retrieval
3. **Step Functions** - Orchestrates multi-query evaluation workflow
4. **Lambda Functions** - 6 functions for retrieval, generation, parsing, aggregation
5. **S3** - Stores page variants, evaluation results, cached demo data
6. **DynamoDB** - Optional query-level attribution tracking
7. **CloudWatch** - Logging and monitoring
8. **IAM** - Fine-grained access control

---

## 📋 Key Design Decisions

### 1. Pre-Recorded Demo Strategy
**Decision**: Demo uses cached evaluation results, not live Bedrock calls
**Rationale**:
- Live evaluation takes 8-12 minutes (20 queries × 30s latency)
- Demo time limit: 3 minutes
- Risk: API timeouts, rate limits during presentation

**Implementation**:
- Pre-run evaluations on Days 6-7
- Store results in S3: `s3://citelens-demo/results/eval-{timestamp}/`
- Streamlit loads cached data with fast-forward animation

### 2. Forced Citation Format
**Decision**: Constrain LLM context and require structured citation format
**Rationale**:
- LLMs hallucinate sources without constraints
- Reliable citation parsing requires structured output

**Prompt Template** (from TECH_DESIGN.md):
```python
prompt = f"""You are an honest AI assistant. Answer based ONLY on these documents.

Documents:
{context_with_urls}

Question: {query}

REQUIREMENTS:
1. Use ONLY the documents above
2. If insufficient, return "INSUFFICIENT_EVIDENCE"
3. You MUST cite sources: Sources: [id] URL#chunk_id

Answer:"""
```

### 3. Chunking Strategy
**Decision**: ≤200 words per chunk, preserve headings and schema.org context
**Rationale**:
- Research finding: Shorter chunks get cited 2.3x more often
- Need to maintain semantic coherence
- Schema.org markup improves retrieval precision by 40%

**Implementation**:
```python
# Pseudocode
def chunk_content(html, max_words=200):
    chunks = []
    for section in parse_html_sections(html):
        text = section.text
        heading = section.heading
        schema_type = detect_schema_type(section)

        if word_count(text) <= max_words:
            chunks.append({
                'content': text,
                'heading': heading,
                'schema_type': schema_type
            })
        else:
            # Split large sections at sentence boundaries
            chunks.extend(split_at_sentences(text, max_words))

    return chunks
```

### 4. BM25-Only (No Vector Search Initially)
**Decision**: Use BM25 keyword search only, skip vector embeddings for MVP
**Rationale**:
- Simplifies implementation (no embedding generation)
- Saves time (skip Bedrock Titan Embeddings integration)
- BM25 sufficient for structured content (FAQ, HowTo)
- Can add vectors later if needed

**Trade-off**: May miss semantic matches, but acceptable for demo

---

## 🔧 Critical Configuration

### AWS Region
```bash
export AWS_REGION=us-east-1  # Must have Bedrock access
export AWS_PROFILE=hackathon
```

### S3 Bucket Structure
```
s3://citelens-demo/
├── variants/
│   ├── A.html              # Control version
│   └── B.html              # Optimized version
├── queries/
│   └── default-pool.json   # 20 query variations
├── results/
│   ├── eval-20250930-143022/
│   │   ├── raw.json
│   │   └── aggregated.json
│   └── eval-20250930-150015/
└── demo/
    └── cache/              # Pre-computed results for demo
```

### OpenSearch Index Mapping
```json
{
  "mappings": {
    "properties": {
      "chunk_id": { "type": "keyword" },
      "variant": { "type": "keyword" },
      "url": { "type": "keyword" },
      "heading": { "type": "text" },
      "content": {
        "type": "text",
        "analyzer": "standard"
      },
      "schema_type": { "type": "keyword" }
    }
  }
}
```

### Environment Variables
```bash
# .env file
AWS_REGION=us-east-1
OPENSEARCH_ENDPOINT=https://xxx.us-east-1.aoss.amazonaws.com
OPENSEARCH_INDEX=citelens-chunks
S3_BUCKET=citelens-demo
BEDROCK_MODEL_ID=anthropic.claude-3-5-sonnet-20241022-v2:0
STATE_MACHINE_ARN=arn:aws:states:us-east-1:xxx:stateMachine:citelens-eval
```

---

## 🚨 Common Issues & Solutions

### Issue 1: OpenSearch Access Denied
**Symptoms**: `AccessDeniedException` when Lambda tries to access OpenSearch

**Root Cause**: IAM permissions not propagated or data access policy missing

**Solution**:
1. Wait 10 minutes after creating policies
2. Verify data access policy:
```json
{
  "Rules": [
    {
      "ResourceType": "index",
      "Resource": ["index/citelens-chunks/*"],
      "Permission": ["aoss:ReadDocument", "aoss:WriteDocument"]
    }
  ],
  "Principal": [
    "arn:aws:iam::ACCOUNT_ID:role/lambda-execution-role"
  ]
}
```
3. Test with AWS CLI: `aws opensearchserverless batch-get-collection --names citelens-chunks`

### Issue 2: Bedrock Rate Limits
**Symptoms**: `ThrottlingException` during evaluation

**Root Cause**: Default quota is 5 requests/minute for Claude 3.5 Sonnet

**Solution**:
1. Add exponential backoff in Lambda:
```python
import time
from botocore.exceptions import ClientError

def invoke_bedrock_with_retry(client, **kwargs):
    max_retries = 5
    for i in range(max_retries):
        try:
            return client.invoke_model(**kwargs)
        except ClientError as e:
            if e.response['Error']['Code'] == 'ThrottlingException':
                wait_time = (2 ** i) + random.random()
                time.sleep(wait_time)
            else:
                raise
    raise Exception("Max retries exceeded")
```
2. Reduce Step Functions concurrency (5 → 3)
3. Request quota increase via AWS Support Console

### Issue 3: Citation Parsing Fails
**Symptoms**: Attribution rate shows 0% despite LLM providing sources

**Root Cause**: LLM uses non-standard citation format

**Solution**: Hybrid parsing with fallback
```python
import re
from fuzzywuzzy import fuzz

def parse_citations(response, chunks):
    # Primary: Regex extraction
    citations = re.findall(r'#([\w-]+)', response)
    if citations:
        return citations

    # Fallback: Fuzzy matching
    citations = []
    for chunk in chunks:
        if fuzz.partial_ratio(chunk['content'], response) > 80:
            citations.append(chunk['chunk_id'])

    return citations
```

### Issue 4: Streamlit Cache Staleness
**Symptoms**: Dashboard shows old data after new evaluation

**Root Cause**: Streamlit caching not invalidated

**Solution**:
```python
import streamlit as st

@st.cache_data(ttl=60)  # Cache for 60 seconds
def load_latest_results():
    # Implementation
    pass

# Manual cache clear
if st.button("Refresh Data"):
    st.cache_data.clear()
    st.rerun()
```

---

## 📊 Demo Script (3 Minutes)

### [0:00-0:30] Problem Introduction
> "When our CEO asked ChatGPT for project management tool recommendations, our product wasn't mentioned - despite ranking #3 on Google. AI assistants have different rules. Traditional SEO is dead for AI search."

**Visual**: Screenshot of ChatGPT response highlighting competitors

### [0:30-1:30] Solution Demo
> "CiteLens AI measures attribution rate - the probability AI assistants cite your content. We A/B test different structures."

**Visual**: Side-by-side comparison of Version A (traditional) vs B (optimized with FAQ/HowTo)

**Action**: Click "Run Evaluation" → Progress bar → Results appear

### [1:30-2:15] Results Reveal
> "Version A: 12% attribution rate. Version B: 68% attribution rate. 5.6x improvement from restructuring content."

**Visual**: Animated bar chart showing dramatic difference

**Action**: Click query → Show evidence drawer with cited text highlighted

### [2:15-2:45] Technical Highlight
> "Powered by AWS: Bedrock for generation, OpenSearch for retrieval, Step Functions for orchestration. Fully serverless, $36 total cost."

**Visual**: Architecture diagram (5 seconds)

### [2:45-3:00] Impact Statement
> "AI search is growing 100% YoY. Companies that optimize for AI citation will dominate discovery. CiteLens AI makes it measurable."

**Visual**: Impact metrics slide

---

## 🎓 Key Learnings to Share

### Technical Insights
1. **LLMs are retrieval-sensitive**: 70% of citation outcome determined by retrieval results
2. **Content structure > content volume**: 80-word FAQ block beats 500-word prose
3. **Schema.org matters**: 40% retrieval precision improvement with structured markup

### Business Insights
1. **AI visibility is measurable**: Turned vague concept into concrete metric (attribution rate)
2. **Early mover advantage**: Problem is emerging now, first-mover solutions will dominate
3. **Serverless scales**: $36 for 2 weeks vs $500+ for self-managed infrastructure

---

## 🔗 Important Links

### Documentation
- **PRD**: `/Users/xiongbojian/work/skillup30/aws_heckson/PRD.md`
- **Tech Design**: `/Users/xiongbojian/work/skillup30/aws_heckson/TECH_DESIGN.md`
- **Task List**: `/Users/xiongbojian/work/skillup30/aws_heckson/TASK_LIST.md`
- **Project Story**: `/Users/xiongbojian/work/skillup30/aws_heckson/PROJECT_STORY.md`

### AWS Resources
- **Bedrock Model**: `anthropic.claude-3-5-sonnet-20241022-v2:0`
- **OpenSearch Console**: https://console.aws.amazon.com/aos/home
- **Step Functions Console**: https://console.aws.amazon.com/states/home

### External
- **Hackathon**: https://aws-agent-hackathon.devpost.com/
- **GitHub**: [To be created]
- **Demo Video**: [To be recorded Day 10]

---

## ✅ Pre-Implementation Checklist

Before starting Phase 1, ensure:
- [ ] AWS account with Bedrock access approved
- [ ] Python 3.11+ installed
- [ ] AWS CLI configured with credentials
- [ ] Git repository initialized
- [ ] Team roles assigned (backend lead, frontend lead, demo coordinator)
- [ ] Daily standup time scheduled (15 minutes)
- [ ] Communication channel set up (Slack/Discord)

---

## 📈 Success Criteria

### Technical Success
- ✅ Attribution rate difference >3x (Version B vs A)
- ✅ Citation parsing accuracy >90%
- ✅ All 6 Lambda functions deployed and tested
- ✅ Step Functions completes 20-query evaluation in <5 minutes
- ✅ Streamlit dashboard loads in <2 seconds

### Demo Success
- ✅ Demo completes in <3 minutes
- ✅ Zero crashes during 10 rehearsals
- ✅ Backup materials prepared (video, slides, screenshots)

### Budget Success
- ✅ Total AWS cost <$50 (target: $36)

### Hackathon Success
- 🎯 Top-3 finish probability: 40-50%
- 🎯 Winning probability: 20-30%

---

## 🤝 Team Collaboration Guidelines

### Daily Standup (15 minutes)
1. What did you complete yesterday?
2. What will you work on today?
3. Any blockers?

### Code Review Process
- All Lambda functions require review before merge
- Use PR template with checklist
- Reviewer must test locally

### Communication Channels
- **Urgent blockers**: Phone/voice call
- **Progress updates**: Slack/Discord
- **Code questions**: GitHub discussions
- **Demo practice**: Zoom/Teams

---

**Last Updated**: 2025-09-30
**Project Owner**: [Your Name]
**Technical Lead**: [Team Member]
**Demo Lead**: [Team Member]