# CiteLens AI - Implementation Task List

**Project Duration**: 14 days (2 weeks)
**Total Estimated Hours**: 84 hours (6 hours/day)
**Team Size**: 2-3 developers

---

## 📊 Progress Tracking

- **Total Tasks**: 56
- **Completed**: 0
- **In Progress**: 0
- **Blocked**: 0

---

## Phase 1: Setup & Infrastructure (Days 1-2) - 14 hours

### Day 1: Environment & Basic Setup (6 hours)

#### 1.1 Environment Configuration
- [ ] **[1h]** Install AWS CLI and configure credentials
- [ ] **[0.5h]** Install AWS CDK CLI (`npm install -g aws-cdk`)
- [ ] **[0.5h]** Install Python 3.11+ and create virtual environment
- [ ] **[0.5h]** Install project dependencies from requirements.txt
- [ ] **[0.5h]** Set up Git repository and initial commit

#### 1.2 AWS Account Setup
- [ ] **[1h]** Request Bedrock model access (Claude 3.5 Sonnet)
  - Navigate to AWS Bedrock console
  - Request model access (can take 1-24 hours)
  - **BLOCKER RISK**: If not approved immediately, use pre-approved account
- [ ] **[0.5h]** Create S3 bucket: `citelens-demo-[your-name]`
- [ ] **[0.5h]** Enable S3 versioning and configure lifecycle rules
- [ ] **[0.5h]** Create DynamoDB table: `citelens-evaluations` (optional - can use S3)

#### 1.3 IAM Configuration
- [ ] **[1h]** Create IAM role for Lambda functions
  - Bedrock invoke permissions
  - OpenSearch data access
  - S3 read/write permissions
  - DynamoDB read/write permissions
  - CloudWatch Logs

### Day 2: OpenSearch Setup (8 hours)

#### 2.1 OpenSearch Serverless Collection
- [ ] **[2h]** Create OpenSearch Serverless collection: `citelens-chunks`
  - Collection type: SEARCH
  - Configure data access policies
  - Configure network access policies
  - **CRITICAL**: Save endpoint URL for later

#### 2.2 Index Creation
- [ ] **[1h]** Define index mapping for `citelens-chunks`
  - Fields: chunk_id, variant, url, heading, content, schema_type
  - Optional: embedding (knn_vector, dimension 1024)
  - Use BM25 analyzer for content field
- [ ] **[1h]** Create index using OpenSearch API
- [ ] **[0.5h]** Test index with sample document

#### 2.3 Access Policies Configuration
- [ ] **[2h]** Configure data access policies
  - Allow Lambda execution role to read/write
  - Allow local development access
  - **COMMON ISSUE**: IAM propagation delay (wait 5-10 minutes)
- [ ] **[0.5h]** Test access from Lambda (create test function)
- [ ] **[1h]** Troubleshoot access denied errors (if any)

---

## Phase 2: Core Backend (Days 3-5) - 22 hours

### Day 3: Retrieval & Generation Lambdas (8 hours)

#### 3.1 Lambda Function: load_variants
- [ ] **[1h]** Create Lambda function scaffold
- [ ] **[1h]** Implement S3 read for page variants
- [ ] **[0.5h]** Parse HTML and extract metadata
- [ ] **[0.5h]** Add error handling (S3 not found, invalid HTML)
- [ ] **[0.5h]** Write unit tests
- [ ] **[0.5h]** Deploy and test

#### 3.2 Lambda Function: opensearch_retrieve
- [ ] **[1.5h]** Create Lambda function with OpenSearch client
- [ ] **[1h]** Implement BM25 search query
  - Match query on content field
  - Filter by variant ID
  - Return top-5 chunks
- [ ] **[0.5h]** Add error handling (timeout, connection failures)
- [ ] **[0.5h]** Write unit tests with mock OpenSearch
- [ ] **[0.5h]** Deploy and test with real OpenSearch

#### 3.3 Lambda Function: bedrock_generate
- [ ] **[1.5h]** Create Lambda function with Bedrock client
- [ ] **[1h]** Implement prompt template (see TECH_DESIGN.md)
  - Constrain context to retrieved chunks
  - Force structured citation format
  - Handle "INSUFFICIENT_EVIDENCE" case
- [ ] **[0.5h]** Add error handling (rate limits, timeouts)
- [ ] **[0.5h]** Add retry logic with exponential backoff
- [ ] **[0.5h]** Deploy and test

### Day 4: Parsing & Aggregation Lambdas (8 hours)

#### 4.1 Lambda Function: parse_attribution
- [ ] **[1h]** Create Lambda function scaffold
- [ ] **[1.5h]** Implement citation parser
  - Regex extraction: `#([\w-]+)` pattern
  - Fallback: Fuzzy matching against chunk content
  - Calculate attribution rate
- [ ] **[0.5h]** Add error handling (unparseable responses)
- [ ] **[0.5h]** Write unit tests (multiple citation formats)
- [ ] **[0.5h]** Deploy and test

#### 4.2 Lambda Function: aggregate_results
- [ ] **[1h]** Create Lambda function scaffold
- [ ] **[1h]** Implement result aggregation logic
  - Calculate overall attribution rate per variant
  - Count cited chunks
  - Identify most/least cited chunks
- [ ] **[0.5h]** Add error handling
- [ ] **[0.5h]** Write unit tests
- [ ] **[0.5h]** Deploy and test

#### 4.3 Lambda Function: save_results
- [ ] **[0.5h]** Create Lambda function scaffold
- [ ] **[0.5h]** Implement S3 write (JSON format)
- [ ] **[0.5h]** Implement DynamoDB write (query-level records)
- [ ] **[0.5h]** Add error handling
- [ ] **[0.5h]** Deploy and test

### Day 5: Step Functions Workflow (6 hours)

#### 5.1 Workflow Definition
- [ ] **[2h]** Create Step Functions state machine
  - LoadVariants state
  - ParallelEvaluation (Map state, max concurrency 5)
  - AggregateResults state
  - SaveToS3 state
  - Error handling and retry policies
- [ ] **[1h]** Configure IAM role for Step Functions
  - Lambda invoke permissions
  - CloudWatch Logs

#### 5.2 Testing & Debugging
- [ ] **[1h]** Test with single query (end-to-end)
- [ ] **[1h]** Test with 5 queries (parallel execution)
- [ ] **[1h]** Debug common issues
  - Lambda timeout errors
  - OpenSearch connection errors
  - Bedrock rate limits

---

## Phase 3: Content & Data (Days 6-7) - 12 hours

### Day 6: Page Variants Creation (6 hours)

#### 6.1 Content Strategy
- [ ] **[0.5h]** Define product/service for demo (e.g., "TaskFlow PM tool")
- [ ] **[0.5h]** Research competitor pages for inspiration
- [ ] **[1h]** Create fact sheet (features, pricing, limitations, use cases)

#### 6.2 Version A (Control Page)
- [ ] **[2h]** Write traditional landing page HTML
  - Product introduction (200 words)
  - Feature list (5-10 items)
  - Pricing table
  - Call-to-action
- [ ] **[0.5h]** Chunk content (≤200 words per chunk)
- [ ] **[0.5h]** Upload to S3: `variants/A.html`

#### 6.3 Version B (Optimized Page)
- [ ] **[3h]** Write structured landing page HTML
  - Definition section (80 words)
  - Use cases (3 specific scenarios)
  - FAQ section (5 questions, schema.org markup)
  - HowTo section (3-5 steps, schema.org markup)
  - Limitations section (explicit boundaries)
  - Pricing & comparison table
- [ ] **[0.5h]** Chunk content (≤200 words per chunk)
- [ ] **[0.5h]** Upload to S3: `variants/B.html`

#### 6.4 Content Indexing
- [ ] **[1h]** Write indexing script (`scripts/index_chunks.py`)
  - Parse HTML variants
  - Extract chunks with headings
  - Detect schema.org types (FAQ, HowTo)
  - Index into OpenSearch
- [ ] **[0.5h]** Run indexing script and verify

### Day 7: Query Pool & Pre-run Evaluations (6 hours)

#### 7.1 Query Pool Generation
- [ ] **[2h]** Create 20 query variations
  - 5 queries: "What is [product]?"
  - 5 queries: "How much does [product] cost?"
  - 5 queries: "How to use [product]?"
  - 5 queries: "Limitations/restrictions of [product]?"
- [ ] **[0.5h]** Save to S3: `queries/default-pool.json`

#### 7.2 Pre-run Evaluations
- [ ] **[1h]** Trigger Step Functions for Variant A (20 queries)
- [ ] **[1h]** Trigger Step Functions for Variant B (20 queries)
- [ ] **[0.5h]** Verify results saved to S3
- [ ] **[1h]** Run 3 more evaluation cycles (for demo backup)

---

## Phase 4: Frontend (Days 8-9) - 14 hours

### Day 8: Streamlit Dashboard Foundation (8 hours)

#### 8.1 Project Setup
- [ ] **[0.5h]** Install Streamlit: `pip install streamlit plotly altair`
- [ ] **[0.5h]** Create `app.py` entry point
- [ ] **[0.5h]** Configure Streamlit settings (theme, layout)

#### 8.2 Page 1: A/B Comparison
- [ ] **[2h]** Create A/B comparison layout
  - Two-column layout (st.columns)
  - Load variants from S3
  - Render HTML content
  - Highlight structural differences
- [ ] **[1h]** Add "Run Evaluation" button
  - Trigger Step Functions (or load cached results)
  - Show spinner with progress bar
  - Handle errors gracefully

#### 8.3 Page 2: Results Dashboard
- [ ] **[2h]** Create metrics display
  - Three metric cards (Variant A rate, Variant B rate, improvement factor)
  - Plotly bar chart (attribution rate comparison)
  - Color coding (green for B, red for A)
- [ ] **[1h]** Add query list with expandable details
  - For each query: question, answer, sources
  - Highlight cited chunks
  - Show "attributed" vs "not attributed" status

#### 8.4 Data Loading
- [ ] **[1h]** Implement S3 result loading
  - Read latest evaluation run
  - Parse JSON results
  - Store in st.session_state

### Day 9: Evidence Viewer & Polish (6 hours)

#### 9.1 Evidence Drill-Down
- [ ] **[2h]** Create evidence viewer component
  - Click query → show detailed breakdown
  - Display full AI answer
  - Highlight cited text from our pages
  - Show chunk IDs and URLs

#### 9.2 Visual Improvements
- [ ] **[2h]** Add custom CSS
  - Color scheme (green/red for A/B)
  - Typography improvements
  - Spacing and padding adjustments
- [ ] **[1h]** Add animations
  - Progress bar during evaluation
  - Chart animations (Plotly transitions)
  - Smooth expand/collapse

#### 9.3 Error Handling
- [ ] **[1h]** Add error boundaries
  - Handle missing cached data
  - Handle S3 connection errors
  - Show user-friendly error messages

---

## Phase 5: Demo & Polish (Days 10-14) - 22 hours

### Day 10: Demo Recording (4 hours)

#### 10.1 Offline Mode Setup
- [ ] **[1h]** Create local JSON cache
  - Copy evaluation results from S3 to `demo/cache/`
  - Configure Streamlit to use local files
  - Test offline mode (disconnect from internet)

#### 10.2 Demo Recording
- [ ] **[1h]** Record screen capture (3 minutes)
  - Problem introduction (30s)
  - A/B comparison (60s)
  - Results reveal (60s)
  - Technical highlight (30s)
- [ ] **[1h]** Edit video
  - Add intro/outro slides
  - Add background music (optional)
  - Export in multiple formats (MP4, WebM)

#### 10.3 Backup Preparation
- [ ] **[1h]** Create backup materials
  - Export dashboard as screenshots
  - Create fallback slides (PDF)
  - Prepare video walkthrough

### Day 11: Visual Polish (6 hours)

#### 11.1 Design Improvements
- [ ] **[2h]** Improve color scheme
  - Use professional color palette
  - Ensure WCAG accessibility
  - Apply consistently across all pages

#### 11.2 Chart Enhancements
- [ ] **[2h]** Improve Plotly charts
  - Add annotations
  - Improve axis labels
  - Add hover tooltips with details

#### 11.3 Responsive Design
- [ ] **[2h]** Test on different screen sizes
  - Desktop (1920x1080)
  - Laptop (1366x768)
  - Tablet (optional)
  - Fix layout issues

### Day 12: Rehearsal & Fixes (6 hours)

#### 12.1 Demo Rehearsal
- [ ] **[2h]** Practice demo 5 times
  - Time each section
  - Identify stumbling points
  - Refine talking points

#### 12.2 Bug Fixes
- [ ] **[2h]** Fix issues discovered during rehearsal
  - Streamlit crashes
  - Chart rendering issues
  - Data loading errors

#### 12.3 Documentation
- [ ] **[2h]** Update README.md
  - Installation instructions
  - Demo instructions
  - Architecture diagram

### Day 13: Final Rehearsal (4 hours)

#### 13.1 Full Demo Run
- [ ] **[2h]** Practice demo 5 more times
  - With different team members
  - With non-technical audience
  - Time: Must be <3 minutes

#### 13.2 Q&A Preparation
- [ ] **[2h]** Prepare answers for common questions
  - "Does this work on real ChatGPT?" → Validation study
  - "Why Bedrock instead of OpenAI?" → AWS integration, cost
  - "What's the business model?" → SaaS platform, API
  - "How scalable is this?" → Serverless, auto-scaling

### Day 14: Buffer & Final Prep (2 hours)

#### 14.1 Final Checklist
- [ ] **[0.5h]** Test all backup plans
  - Video playback
  - Slide deck
  - Screenshots

#### 14.2 Team Coordination
- [ ] **[0.5h]** Assign roles
  - Primary presenter
  - Demo operator
  - Q&A responder

#### 14.3 Submission
- [ ] **[1h]** Submit to Devpost
  - Upload demo video
  - Write project description
  - Add links (GitHub, live demo)
  - Add team member details

---

## 🚨 Critical Path Items (Must Not Slip)

1. **Day 2**: OpenSearch setup and access policies ⚠️
2. **Day 5**: Step Functions end-to-end test ⚠️
3. **Day 7**: Pre-run evaluations complete ⚠️
4. **Day 10**: Demo recording finished ⚠️

---

## ⚡ Quick Wins (Low Effort, High Impact)

- Pre-generate 5 evaluation runs (not just 1)
- Use Streamlit caching aggressively
- Copy-paste code examples from TECH_DESIGN.md
- Use ChatGPT/Claude to generate query variations

---

## 🔧 Troubleshooting Checklist

### OpenSearch Access Denied
- Wait 10 minutes for IAM propagation
- Check data access policy includes Lambda role
- Verify network access policy allows public access
- Test with AWS CLI: `aws opensearchserverless get-collection`

### Bedrock Rate Limit
- Add exponential backoff in Lambda
- Reduce concurrent Step Functions invocations (5 → 3)
- Request quota increase via AWS Support

### Streamlit Cache Issues
- Clear cache: `st.cache_data.clear()`
- Restart Streamlit server
- Check S3 file timestamps

---

## 📈 Success Metrics

- ✅ Attribution rate difference >3x (Version B vs A)
- ✅ Citation parsing accuracy >90%
- ✅ Demo completes in <3 minutes
- ✅ Zero crashes during 10 rehearsals
- ✅ Total AWS cost <$50

---

**Last Updated**: 2025-09-30
**Next Review**: After Day 5 (midpoint check-in)