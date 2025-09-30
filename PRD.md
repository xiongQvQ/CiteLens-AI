# CiteLens AI - 产品需求文档 (PRD)
**Product Requirements Document**

---

## 📋 项目概述 / Project Overview

### 中文版
**项目名称**: CiteLens AI (引证透镜)
**项目定位**: AI 可见性优化平台
**核心价值**: 帮助企业优化内容结构,提升在 AI 助手(ChatGPT/Claude/Perplexity)中的引用率

**一句话描述**: 通过 A/B 测试和智能分析,让你的内容更容易被 AI 助手引用和推荐

### English Version
**Project Name**: CiteLens AI
**Positioning**: AI Visibility Optimization Platform
**Core Value**: Help businesses optimize content structure to increase citation rates in AI assistants (ChatGPT/Claude/Perplexity)

**Tagline**: Make AI Assistants Recommend You Through Data-Driven Content Optimization

---

## 🎯 问题与解决方案 / Problem & Solution

### 问题场景 (Problem Statement)
1. **AI 搜索崛起**: ChatGPT Search、Perplexity、Google AI Overview 正在取代传统搜索引擎
2. **传统 SEO 失效**: AI 助手不看 backlinks 和 meta tags,而是基于内容质量和结构引用
3. **不可测量**: 企业无法知道为什么 AI 助手选择引用竞争对手而非自己
4. **无法优化**: 没有工具可以系统性地测试和优化"AI 可见性"

### 解决方案 (Solution)
**CiteLens AI** 提供:
- ✅ **A/B 测试平台**: 对比不同内容结构的引用效果
- ✅ **归因率测量**: 量化"被 AI 引用的概率"
- ✅ **智能优化建议**: 基于 AWS Bedrock 自动生成改进方案
- ✅ **竞品对比**: 分析为什么竞争对手被优先引用

---

## 👥 目标用户 / Target Users

### 主要用户 (Primary)
1. **SaaS 产品营销人员** - 希望 AI 助手推荐自家产品
2. **内容团队负责人** - 需要优化知识库/文档的 AI 可见性
3. **SEO 专业人士** - 寻找下一代 SEO 优化工具

### 次要用户 (Secondary)
1. **产品经理** - 评估 AI 渠道的获客潜力
2. **增长团队** - 寻找新的流量增长点

---

## 🎪 Hackathon Demo 核心功能 / Core Features for Demo

### 优先级 P0 (必须完成)
1. **内容变体展示**
   - 同一产品的 A/B 两版落地页
   - 结构化差异可视化(FAQ vs HowTo vs Definition)

2. **评估引擎**
   - 输入问题集(10-20 个相关问题)
   - 自动触发 AWS Bedrock 评估
   - 展示"快进播放"效果(预录制结果)

3. **归因率仪表盘**
   - 主视图: A vs B 归因率对比柱状图
   - 次视图: 具体问题的引用详情
   - 证据抽屉: 点击查看被引用的文本片段

4. **对照实验**
   - "去我页"模式: 展示没有我们内容时的对比
   - 效果差异可视化

### 优先级 P1 (Nice to have)
5. **智能建议生成器**
   - 基于评估结果自动生成优化建议
   - 展示"下一版本"的内容改进点

6. **竞品快照对比**
   - 导入竞争对手页面快照
   - 分析其引用优势

---

## 🎬 Demo 用户旅程 / Demo User Journey

### 3 分钟演示流程

#### [0:00-0:30] 问题展示
**操作**:
- 打开 Streamlit 界面,显示"问题演示"页面
- 展示一个 AI 助手对话截图: "推荐项目管理工具" → 回答中没有我们的产品
- 高亮显示竞争对手被引用

**脚本**:
> "当用户问 AI 助手推荐产品时,为什么你的产品没被提到?传统 SEO 已经无法解决这个问题。"

#### [0:30-1:30] 解决方案演示
**操作**:
- 切换到"A/B 测试"页面
- 左右分屏展示版本 A(当前页面) vs 版本 B(优化页面)
- 高亮结构差异: A 缺少 FAQ,B 有完整 FAQ/HowTo
- 点击"运行评估"按钮 → 触发预录制动画

**脚本**:
> "CiteLens AI 让你 A/B 测试不同内容结构。这是我们产品的两个版本,功能相同但结构不同。"

#### [1:30-2:15] 结果可视化
**操作**:
- 仪表盘自动刷新,显示结果
- 柱状图动画: A 归因率 12% → B 归因率 68%
- 点击某个问题 → 展开"证据抽屉"
- 高亮显示被引用的具体文本段落

**脚本**:
> "结果显示:优化后的版本 B 归因率提升 5.6 倍。点开任意问题,可以看到 AI 助手引用了我们哪些内容。"

#### [2:15-2:45] 技术亮点(简化版)
**操作**:
- 快速切换到"系统架构"页面(5 秒)
- 展示 AWS 服务集成图标流

**脚本**:
> "这由 AWS Bedrock 驱动,Step Functions 编排多轮评估,OpenSearch 提供检索能力。完全 Serverless 架构。"

#### [2:45-3:00] 商业价值
**操作**:
- 展示"影响预估"页面
- 动画显示: 归因率提升 → 流量增长 → 潜在客户转化

**脚本**:
> "对 SaaS 公司,这可能意味着每月新增 10,000+ 合格潜在客户。AI 正在重塑流量获取,你准备好了吗?"

---

## 🎨 UI/UX 设计要求 / UI/UX Requirements

### Streamlit 界面结构
```
├── 🏠 首页 (Problem Demo)
│   ├── AI 对话截图展示区
│   └── 问题说明文字
│
├── 🧪 A/B 测试页
│   ├── 左侧: 版本 A 内容预览
│   ├── 右侧: 版本 B 内容预览
│   ├── 结构差异高亮
│   └── [运行评估] 按钮
│
├── 📊 结果仪表盘
│   ├── 归因率对比图表
│   ├── 问题列表(可展开)
│   ├── 证据抽屉(点击查看引用文本)
│   └── [导出报告] 按钮
│
├── 🔬 对照实验
│   ├── "去我页"模式开关
│   └── 效果差异对比
│
├── 💡 优化建议(可选)
│   └── AI 生成的改进建议列表
│
└── 🏗️ 系统架构(可选)
    └── AWS 服务集成流程图
```

### 设计原则
1. **简洁优先**: 去除一切非必要元素
2. **对比明显**: 使用颜色编码(绿色=我们,红色=竞争对手)
3. **动画反馈**: 评估过程使用进度条和动画
4. **一键触达**: 所有核心功能不超过 2 次点击

---

## 📊 核心指标 / Key Metrics

### 产品指标
- **归因率 (Attribution Rate)**: 被引用回答的占比
- **覆盖度 (Coverage)**: 同一页面内被引用的不同段落数
- **鲁棒性 (Robustness)**: 不同问法下的归因稳定度
- **提升倍数 (Improvement Factor)**: A vs B 的归因率比值

### Demo 成功指标
- ✅ 评委能在 30 秒内理解问题
- ✅ 结果可视化清晰易懂
- ✅ 技术亮点在 15 秒内传达完毕
- ✅ Demo 全程无卡顿/报错

---

## 🚀 技术栈 / Tech Stack

### 前端 (Streamlit)
- **框架**: Streamlit (Python)
- **图表库**: Plotly / Altair
- **UI 组件**: Streamlit Components

### 后端 (AWS)
- **LLM**: AWS Bedrock (Claude 3.5 Sonnet)
- **检索**: OpenSearch Serverless
- **编排**: Step Functions
- **存储**: S3 (页面内容 + 评估结果)
- **分发**: CloudFront (可选,如需真实 A/B 分流)

### 数据流
```
用户触发评估
  → Streamlit 调用 Step Functions
  → Step Functions 编排:
      1. 从 S3 读取页面变体
      2. OpenSearch 检索 top-k 片段
      3. Bedrock 生成带引用的回答
      4. 解析引用归因
      5. 写入结果到 S3
  → Streamlit 读取结果
  → 可视化展示
```

---

## 📅 开发时间表 / Development Timeline

### 两周冲刺计划 (假设 Hackathon 截止 2 周)

#### 第 1 周: 基础架构
- **Day 1-2**: AWS 基础设施搭建 (CDK/Terraform)
  - OpenSearch 集群
  - Bedrock API 权限配置
  - S3 Bucket 创建

- **Day 3-4**: 评估引擎开发
  - Step Functions 工作流定义
  - Bedrock prompt 工程
  - 归因解析逻辑

- **Day 5-6**: 数据准备
  - 创建 A/B 两版页面内容
  - 准备 20 个问题集
  - 预运行评估(录制结果)

- **Day 7**: 集成测试
  - 端到端流程验证

#### 第 2 周: Demo 打磨
- **Day 8-9**: Streamlit 界面开发
  - 首页问题演示
  - A/B 对比页面
  - 结果仪表盘

- **Day 10-11**: 视觉优化 ⭐
  - 图表美化
  - 动画效果
  - 响应式布局
  - 颜色方案统一

- **Day 12**: 演示录制
  - 预录评估结果
  - 准备备用数据
  - 测试离线模式

- **Day 13-14**: 演讲准备
  - Demo 脚本打磨
  - 10 次完整演练
  - 准备 Q&A
  - 制作备用 PPT

---

## 🎯 成功标准 / Success Criteria

### Hackathon 评审维度
1. **创新性 (30%)**: ✅ 新兴问题 + 科学方法
2. **技术实现 (25%)**: ✅ 6+ AWS 服务集成
3. **AWS 集成 (20%)**: ✅ Bedrock 核心 + 深度使用
4. **用户体验 (15%)**: ⚠️ 需要打磨(重点优化项)
5. **演示质量 (10%)**: ✅ 清晰流程 + 备用方案

### 最小可接受标准 (MVP)
- ✅ 至少 2 个页面变体可对比
- ✅ 至少 10 个问题的评估结果
- ✅ 归因率可视化仪表盘可用
- ✅ 3 分钟 demo 可流畅完成
- ✅ 技术架构清晰可解释

### 理想标准 (Stretch Goals)
- 🎯 实时触发评估(非预录)
- 🎯 竞品对比分析功能
- 🎯 AI 自动生成优化建议
- 🎯 转化漏斗追踪

---

## ⚠️ 风险与对策 / Risks & Mitigations

### 高优先级风险
1. **Demo 时间风险** ⚠️⚠️⚠️
   - 风险: 实时 LLM 调用需 30-60 秒
   - 对策: **必须使用预录结果 + 快进动画**

2. **技术复杂度风险** ⚠️⚠️
   - 风险: 评委可能迷失在技术细节中
   - 对策: 简化叙事,问题优先,技术最小化

3. **用户体验风险** ⚠️⚠️
   - 风险: Streamlit 原生界面不够精美
   - 对策: 使用自定义 CSS + Plotly 动画

### 中优先级风险
4. **网络依赖风险** ⚠️
   - 风险: Hackathon 现场网络不稳定
   - 对策: 离线模式 + 本地数据 + 备用 PPT

5. **价值传达风险** ⚠️
   - 风险: 评委不理解"AI 可见性"的重要性
   - 对策: 前 30 秒用具体案例建立问题意识

---

## 📚 附录 / Appendix

### A. 问题集示例 (Query Pool Example)
针对"项目管理工具"的 20 个问法变体:
1. "What's the best project management tool?"
2. "Recommend a PM tool for small teams"
3. "Project management software comparison"
4. "How to choose a project tracker?"
5. "PM tool with best integrations"
... (以此类推)

### B. 页面结构对比示例
**版本 A (当前页面)**:
- 产品介绍段落(200 字)
- 功能列表(5 条)
- 价格表

**版本 B (优化页面)**:
- 定义段落(80 字,结构化)
- 适用场景(3 条,具体)
- FAQ(5 个常见问题)
- How-To 步骤(3-5 步)
- 限制说明(明确边界)
- 价格 & 配额对比表

### C. 归因解析示例
**LLM 输出**:
```
Answer: For small teams, I recommend three tools...

Sources:
- https://example.com/landing?variant=B#faq-pricing - "Pricing starts at $10/user/month"
- https://competitor.com/page#overview - "Feature comparison table"
```

**解析结果**:
```json
{
  "total_sources": 2,
  "our_sources": 1,
  "attribution_rate": 0.5,
  "cited_chunks": ["faq-pricing"]
}
```

---

## ✅ Checklist 在提交前

- [ ] 至少 2 个页面变体已创建
- [ ] 20 个问题的评估已预运行
- [ ] Streamlit 仪表盘所有页面可访问
- [ ] Demo 流程已演练 10 次以上
- [ ] 备用方案(PPT/视频)已准备
- [ ] AWS 资源已部署且可访问
- [ ] 技术架构图已制作
- [ ] 3 分钟演讲稿已背熟
- [ ] Q&A 常见问题已准备答案
- [ ] 团队分工已明确

---

**文档版本**: v1.0
**最后更新**: 2025-09-30
**负责人**: [待填写]
**联系方式**: [待填写]