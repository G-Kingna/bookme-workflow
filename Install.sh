#!/bin/bash

# ================================================
# AI-Powered Tech Note Workflow - 一键安装脚本
# ================================================

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo ""
echo "🚀 开始安装 AI 技术笔记工作流..."
echo ""

# ------------------------------------------------
# 1. 检查依赖
# ------------------------------------------------

echo "📦 检查依赖..."

# 检查 Claude Code
if ! command -v claude &> /dev/null; then
  echo -e "${RED}❌ 未找到 Claude Code，请先安装：${NC}"
  echo "   npm install -g @anthropic-ai/claude-code"
  echo "   然后重新运行此脚本"
  exit 1
fi
echo -e "${GREEN}✅ Claude Code 已安装${NC}"

# 检查 uvx
if ! command -v uvx &> /dev/null; then
  echo -e "${RED}❌ 未找到 uvx，请先安装：${NC}"
  echo "   curl -LsSf https://astral.sh/uv/install.sh | sh"
  echo "   然后重新运行此脚本"
  exit 1
fi
echo -e "${GREEN}✅ uvx 已安装${NC}"

echo ""

# ------------------------------------------------
# 2. 获取 Obsidian vault 路径
# ------------------------------------------------

echo "📁 配置 Obsidian vault 路径..."
echo -e "${YELLOW}请输入你的 Obsidian vault 完整路径（例如：/Users/yourname/Documents/MyVault）：${NC}"
read -r VAULT_PATH

if [ ! -d "$VAULT_PATH" ]; then
  echo -e "${RED}❌ 路径不存在：$VAULT_PATH${NC}"
  exit 1
fi
echo -e "${GREEN}✅ vault 路径已确认：$VAULT_PATH${NC}"

echo ""

# ------------------------------------------------
# 3. 配置 Claude Code MCP
# ------------------------------------------------

echo "⚙️  配置 Obsidian MCP..."

CLAUDE_CONFIG_DIR="$HOME/.claude"
CLAUDE_CONFIG_FILE="$CLAUDE_CONFIG_DIR/claude_desktop_config.json"
UVX_PATH=$(which uvx)

mkdir -p "$CLAUDE_CONFIG_DIR"

if [ -f "$CLAUDE_CONFIG_FILE" ]; then
  # 备份已有配置
  cp "$CLAUDE_CONFIG_FILE" "$CLAUDE_CONFIG_FILE.bak"
  echo -e "${YELLOW}⚠️  已备份原配置到 $CLAUDE_CONFIG_FILE.bak${NC}"
fi

cat > "$CLAUDE_CONFIG_FILE" << EOF
{
  "mcpServers": {
    "obsidian": {
      "command": "$UVX_PATH",
      "args": ["mcp-obsidian", "$VAULT_PATH"]
    }
  }
}
EOF

echo -e "${GREEN}✅ MCP 配置完成${NC}"

echo ""

# ------------------------------------------------
# 4. 创建 save-note 脚本
# ------------------------------------------------

echo "📝 创建 save-note.sh 脚本..."

mkdir -p ~/scripts

cat > ~/scripts/save-note.sh << 'EOF'
#!/bin/bash

CONTENT=$(pbpaste)

if [ -z "$CONTENT" ]; then
  osascript -e 'display notification "剪贴板为空，请先执行 Chrome Shortcut /capture" with title "Save to Obsidian ❌"'
  exit 1
fi

PROMPT="请将以下内容整理成技术学习笔记，格式：
# [文章标题]
**来源**：[URL]
**日期**：[今天日期]
## 一句话总结
## 核心概念
## 关键代码/命令
## 立刻能用上的点
## 延伸学习方向
通过 Obsidian MCP 存入 Resources/Tech/ 文件夹，文件名英文小写短横线连接，完成后输出：✅ 已存入路径

内容如下：
$CONTENT"

echo "$PROMPT" > /tmp/note_input.txt

osascript <<APPLESCRIPT
tell application "Terminal"
  activate
  do script "export PATH='/usr/local/bin:/opt/homebrew/bin:$PATH' && claude < /tmp/note_input.txt"
end tell
APPLESCRIPT
EOF

chmod +x ~/scripts/save-note.sh
echo -e "${GREEN}✅ save-note.sh 已创建${NC}"

echo ""

# ------------------------------------------------
# 5. 添加 scripts 到 PATH
# ------------------------------------------------

echo "🔧 配置 PATH..."

SHELL_RC="$HOME/.zshrc"
if [ -n "$BASH_VERSION" ]; then
  SHELL_RC="$HOME/.bashrc"
fi

if ! grep -q 'scripts:$PATH' "$SHELL_RC" 2>/dev/null; then
  echo 'export PATH="$HOME/scripts:$PATH"' >> "$SHELL_RC"
  echo -e "${GREEN}✅ 已添加 ~/scripts 到 PATH${NC}"
else
  echo -e "${GREEN}✅ PATH 已包含 ~/scripts${NC}"
fi

echo ""

# ------------------------------------------------
# 6. 创建 Obsidian 目录结构
# ------------------------------------------------

echo "📂 初始化 Obsidian 目录结构..."

mkdir -p "$VAULT_PATH/Resources/Tech"
mkdir -p "$VAULT_PATH/Resources/Inbox"
mkdir -p "$VAULT_PATH/Reviews"

echo -e "${GREEN}✅ 目录结构已创建${NC}"

echo ""
echo "================================================"
echo -e "${GREEN}🎉 安装完成！${NC}"
echo "================================================"
echo ""
echo "接下来需要手动完成："
echo ""
echo "1. 在 Claude in Chrome 扩展中创建 Shortcut："
echo "   命令名：capture"
echo "   提示词：读取当前页面 URL 和正文（≤3000字），复制到剪贴板，完成后回复：✅ 已复制"
echo ""
echo "2. 重启终端或执行：source $SHELL_RC"
echo ""
echo "3. 使用方式："
echo "   浏览文章 → 执行 /capture → 终端输入 save-note"
echo ""