# CiteLens AI - Prerequisites Installation Guide

**完成时间**: 15-20 分钟

---

## 🔧 必需工具安装

### 1. AWS CLI v2 安装

#### macOS 安装

```bash
# 下载安装包
curl "https://awscli.amazonaws.com/AWSCLIV2.pkg" -o "AWSCLIV2.pkg"

# 安装
sudo installer -pkg AWSCLIV2.pkg -target /

# 验证安装
aws --version
# 应该显示: aws-cli/2.x.x Python/3.x.x Darwin/xx.x.x botocore/2.x.x
```

#### 或者使用 Homebrew (推荐)

```bash
# 安装 Homebrew (如果没有)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 安装 AWS CLI
brew install awscli

# 验证
aws --version
```

#### Linux 安装

```bash
# 下载
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"

# 解压
unzip awscliv2.zip

# 安装
sudo ./aws/install

# 验证
aws --version
```

#### Windows 安装

```powershell
# 下载安装器
# https://awscli.amazonaws.com/AWSCLIV2.msi

# 运行安装器，然后验证
aws --version
```

---

### 2. AWS CLI 配置

#### 获取 AWS 凭证

1. **登录 AWS 控制台**
   ```
   https://console.aws.amazon.com/
   ```

2. **创建 IAM 用户访问密钥**
   - 导航到 IAM → Users → 你的用户名
   - 点击 "Security credentials" 标签
   - 点击 "Create access key"
   - 选择 "CLI" 用例
   - 下载或保存:
     - Access Key ID
     - Secret Access Key

#### 配置 CLI

```bash
# 运行配置向导
aws configure

# 提示输入:
# AWS Access Key ID [None]: AKIAIOSFODNN7EXAMPLE
# AWS Secret Access Key [None]: wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
# Default region name [None]: us-east-1  # 或 ap-southeast-1 (新加坡)
# Default output format [None]: json
```

#### 验证配置

```bash
# 检查当前身份
aws sts get-caller-identity

# 应该返回:
# {
#     "UserId": "AIDACKCEVSQ6C2EXAMPLE",
#     "Account": "123456789012",
#     "Arn": "arn:aws:iam::123456789012:user/your-username"
# }
```

---

### 3. Python 3.11+ 安装

#### macOS

```bash
# 使用 Homebrew
brew install python@3.11

# 验证
python3.11 --version

# 设置为默认 (可选)
echo 'alias python=python3.11' >> ~/.zshrc
source ~/.zshrc
```

#### Linux (Ubuntu/Debian)

```bash
# 添加 deadsnakes PPA
sudo add-apt-repository ppa:deadsnakes/ppa
sudo apt update

# 安装
sudo apt install python3.11 python3.11-venv python3.11-dev

# 验证
python3.11 --version
```

#### Windows

```powershell
# 下载安装器
# https://www.python.org/downloads/release/python-3110/

# 或使用 Chocolatey
choco install python --version=3.11.0

# 验证
python --version
```

---

### 4. Node.js 18+ 安装 (用于 AWS CDK)

#### macOS

```bash
# 使用 Homebrew
brew install node@18

# 或使用 nvm (推荐)
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
source ~/.zshrc
nvm install 18
nvm use 18

# 验证
node --version  # 应该是 v18.x.x
npm --version
```

#### Linux

```bash
# 使用 nvm
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
source ~/.bashrc
nvm install 18
nvm use 18

# 验证
node --version
npm --version
```

#### Windows

```powershell
# 下载安装器
# https://nodejs.org/en/download/

# 或使用 Chocolatey
choco install nodejs --version=18.0.0

# 验证
node --version
npm --version
```

---

### 5. Git 安装

#### macOS

```bash
# 使用 Homebrew
brew install git

# 或 macOS 自带 (较旧版本)
git --version
```

#### Linux

```bash
# Ubuntu/Debian
sudo apt install git

# CentOS/RHEL
sudo yum install git

# 验证
git --version
```

#### Windows

```powershell
# 下载安装器
# https://git-scm.com/download/win

# 或使用 Chocolatey
choco install git

# 验证
git --version
```

---

## ✅ 安装验证清单

运行以下命令验证所有工具已正确安装:

```bash
# AWS CLI
aws --version
# 期望: aws-cli/2.x.x

# AWS 配置
aws sts get-caller-identity
# 期望: 显示你的 AWS 账户信息

# Python
python3.11 --version
# 期望: Python 3.11.x

# Node.js
node --version
# 期望: v18.x.x

# npm
npm --version
# 期望: 9.x.x 或更高

# Git
git --version
# 期望: git version 2.x.x

# pip
python3.11 -m pip --version
# 期望: pip 23.x.x
```

---

## 🌍 区域选择建议

### 推荐区域

根据您的位置和 Bedrock 可用性:

| 区域 | 区域代码 | Bedrock 可用 | 延迟 (从中国) |
|------|----------|-------------|---------------|
| **US East (N. Virginia)** | `us-east-1` | ✅ 是 | ~200ms |
| **US West (Oregon)** | `us-west-2` | ✅ 是 | ~150ms |
| **Asia Pacific (Singapore)** | `ap-southeast-1` | ✅ 是 | ~50ms ⭐ |
| **Asia Pacific (Tokyo)** | `ap-northeast-1` | ✅ 是 | ~80ms |

**建议**: 如果您在亚洲，使用 `ap-southeast-1` (新加坡) 以获得最低延迟。

### 更新项目区域配置

如果使用非 `us-east-1` 区域，需要更新以下文件:

1. **`.env` 文件**:
```bash
AWS_REGION=ap-southeast-1  # 改为你的区域
```

2. **`README.md` 中的所有命令**:
```bash
# 将所有 --region us-east-1 改为你的区域
aws bedrock list-foundation-models --region ap-southeast-1
```

3. **`infrastructure/app.py`**:
```python
region = os.environ.get('CDK_DEFAULT_REGION', 'ap-southeast-1')
```

---

## 🚨 常见安装问题

### AWS CLI 无法识别

**问题**: `zsh: command not found: aws`

**解决方案**:
```bash
# macOS - 检查安装路径
which aws
# 如果没有结果，重新安装或添加到 PATH:
export PATH="/usr/local/bin:$PATH"
echo 'export PATH="/usr/local/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc

# 或使用完整路径
/usr/local/bin/aws --version
```

### Python 版本冲突

**问题**: 系统有多个 Python 版本

**解决方案**:
```bash
# 使用特定版本
python3.11 -m venv venv

# 或创建别名
alias python=python3.11
alias pip=pip3.11
```

### npm 权限错误

**问题**: `EACCES: permission denied`

**解决方案**:
```bash
# 配置 npm 使用用户目录
mkdir ~/.npm-global
npm config set prefix '~/.npm-global'
echo 'export PATH=~/.npm-global/bin:$PATH' >> ~/.zshrc
source ~/.zshrc
```

### AWS 凭证配置错误

**问题**: `Unable to locate credentials`

**解决方案**:
```bash
# 检查配置文件
cat ~/.aws/credentials
cat ~/.aws/config

# 重新配置
aws configure

# 或手动编辑
nano ~/.aws/credentials
```

---

## 📝 快速配置脚本

保存为 `check_prerequisites.sh`:

```bash
#!/bin/bash

echo "检查必需工具安装状态..."
echo ""

# 检查 AWS CLI
if command -v aws &> /dev/null; then
    echo "✅ AWS CLI: $(aws --version)"
else
    echo "❌ AWS CLI 未安装"
fi

# 检查 Python
if command -v python3.11 &> /dev/null; then
    echo "✅ Python: $(python3.11 --version)"
else
    echo "❌ Python 3.11 未安装"
fi

# 检查 Node.js
if command -v node &> /dev/null; then
    echo "✅ Node.js: $(node --version)"
else
    echo "❌ Node.js 未安装"
fi

# 检查 npm
if command -v npm &> /dev/null; then
    echo "✅ npm: $(npm --version)"
else
    echo "❌ npm 未安装"
fi

# 检查 Git
if command -v git &> /dev/null; then
    echo "✅ Git: $(git --version)"
else
    echo "❌ Git 未安装"
fi

# 检查 AWS 配置
echo ""
echo "检查 AWS 配置..."
if aws sts get-caller-identity &> /dev/null; then
    echo "✅ AWS 凭证已配置"
    aws sts get-caller-identity
else
    echo "❌ AWS 凭证未配置或无效"
fi

echo ""
echo "检查完成！"
```

使用方法:
```bash
chmod +x check_prerequisites.sh
./check_prerequisites.sh
```

---

## 🎯 下一步

完成所有工具安装后:

1. ✅ 验证所有工具版本
2. ✅ 配置 AWS CLI 凭证
3. ✅ 选择合适的 AWS 区域
4. 🔄 继续 [README.md](README.md) 的 Part 1: AWS Account Setup
5. 🔄 运行 `./scripts/setup_aws.sh` 自动化 AWS 配置

---

**需要帮助?** 查看:
- AWS CLI 官方文档: https://docs.aws.amazon.com/cli/
- Python 官方文档: https://www.python.org/downloads/
- Node.js 官方文档: https://nodejs.org/