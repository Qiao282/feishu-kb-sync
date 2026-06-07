#!/bin/bash
# 飞书知识库画板同步 - 一键安装脚本
set -e

echo "========================================"
echo "  飞书知识库画板同步 - 安装"
echo "========================================"

# 检查 Node.js
if ! command -v node &> /dev/null; then
    echo "请先安装 Node.js v16+: https://nodejs.org"
    exit 1
fi
echo "✅ Node.js $(node --version)"

# 安装 lark-cli
echo "安装 lark-cli..."
npm install -g @larksuite/cli

# 创建配置目录
mkdir -p ~/.lark-cli/sync
mkdir -p ~/Desktop/diagrams

# 安装 whiteboard-cli（验证可用）
echo "验证 whiteboard-cli..."
npx -y @larksuite/whiteboard-cli@^0.2.11 -v

# 复制 SKILL.md 到 Claude Code skills 目录
SKILL_DIR=~/Desktop/.agents/skills/feishu-kb-sync
mkdir -p "$SKILL_DIR"
cp SKILL.md "$SKILL_DIR/"
cp -r templates/ "$SKILL_DIR/"

echo ""
echo "========================================"
echo "  安装完成！"
echo "========================================"
echo ""
echo "下一步："
echo "1. 在飞书开放平台创建应用，获取 App ID 和 Secret"
echo "2. 运行: lark-cli config init --app-id <ID> --app-secret-stdin"
echo "3. 运行: lark-cli auth login --recommend"
echo "4. 编辑 ~/.lark-cli/sync/tag-boards.json 填入你的配置"
echo "5. 重启 Claude Code，说 '同步'"
