# 📚 AI-Powered Tech Note Workflow

> 一套基于 Claude + Obsidian 的全自动技术笔记工作流：浏览文章 → 一键捕捉 → AI 整理 → 本地存档，全程无需手动复制粘贴。

---

## ✨ 效果演示

```
① 浏览器打开任意技术文章
② 执行 Chrome Shortcut /capture（页面内容自动复制到剪贴板）
③ 终端执行 save-note.sh
④ Claude Code 自动整理成结构化笔记
⑤ ✅ 笔记存入本地 Obsidian vault
```

---

## 🛠 技术栈

| 工具 | 用途 |
|---|---|
| [Claude in Chrome](https://claude.ai) | 读取网页内容，复制到剪贴板 |
| [Claude Code](https://claude.ai/code) | Agent 执行层，自主整理笔记 |
| [Obsidian](https://obsidian.md) | 本地知识库存储 |
| [mcp-obsidian](https://github.com/smithery-ai/mcp-obsidian) | Claude Code 写入 Obsidian 的 MCP 工具 |
| Shell Script | 串联各工具的本地脚本 |

---

## 📐 架构设计

```
Chrome 扩展（沙箱环境）
    │
    │  /capture Shortcut
    │  读取页面 URL + 正文（≤3000字）
    │
    ▼
系统剪贴板（跨环境共享）
    │
    │  save-note.sh
    │  从剪贴板读取内容
    │  拼接提示词
    │
    ▼
Claude Code（本地 Agent）
    │
    │  自主规划并执行
    │  调用 Obsidian MCP
    │
    ▼
本地 Obsidian Vault
Resources/Tech/[文件名].md
```

> 核心设计原则：Chrome 扩展无法直接访问本地文件系统，因此使用**剪贴板作为中转层**，实现浏览器沙箱与本地环境的数据传递。

---

## 🚀 快速开始

### 前置要求

- macOS
- [Claude in Chrome 扩展](https://chrome.google.com/webstore)
- [Claude Code](https://claude.ai/code) 已安装并登录
- [Obsidian](https://obsidian.md) 已安装并创建 vault
- [uvx](https://github.com/astral-sh/uv) 已安装

### 第一步：配置 Obsidian MCP

在 `~/.claude/claude_desktop_config.json` 添加：

```json
{
  "mcpServers": {
    "obsidian": {
      "command": "/Users/你的用户名/.local/bin/uvx",
      "args": ["mcp-obsidian", "/你的vault路径"]
    }
  }
}
```

### 第二步：创建本地脚本

```bash
mkdir -p ~/scripts && cat > ~/scripts/save-note.sh << 'EOF'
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
  do script "export PATH='/Users/$(whoami)/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH' && claude < /tmp/note_input.txt"
end tell
APPLESCRIPT
EOF
chmod +x ~/scripts/save-note.sh
```

### 第三步：配置 Chrome Shortcut

在 Claude in Chrome 扩展中创建新 Shortcut：

- **命令名**：`capture`
- **提示词**：
```
不要做任何分析或整理。
读取当前页面的 URL 和正文原文。
正文超过 3000 字只保留前 3000 字。
将内容复制到剪贴板，格式：

[当前页面完整URL]

[正文原文]

完成后只回复：✅ 已复制到剪贴板
```

### 第四步：使用

```bash
# 添加脚本到 PATH
echo 'export PATH="$HOME/scripts:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

每次使用：
1. 浏览器打开技术文章
2. 执行 Chrome Shortcut `/capture`
3. 终端执行 `save-note`
4. 等待 Terminal 弹出并完成

---

## 📝 笔记输出格式

```markdown
# React Server Components 深度解析

**来源**：https://example.com/article
**日期**：2026-03-24

## 一句话总结
RSC 允许组件在服务端渲染，减少客户端 JavaScript 体积。

## 核心概念
1. **Server Components**：在服务端执行，不发送 JS 到客户端
2. **Client Components**：保留原有行为，通过 "use client" 声明
3. **Streaming**：支持流式渲染，提升首屏性能

## 关键代码/命令
\`\`\`jsx
// 服务端组件（默认）
async function Page() {
  const data = await fetchData()
  return <div>{data}</div>
}
\`\`\`

## 立刻能用上的点
- 数据获取逻辑移到服务端，减少客户端请求
- 大型依赖库只在服务端引入，不影响包体积

## 延伸学习方向
- Next.js App Router 实践
- RSC 与 Suspense 的配合使用
```

---

## 💡 设计思路

### 为什么不用 Claude Desktop Project？

Claude Desktop Project 是「有记忆的对话空间」，每次需要手动触发，且上下文会随对话积累。Claude Code 是真正的 Agent，自主执行完整任务链，更适合这种固定工作流场景。

### 为什么用剪贴板而不是文件？

Chrome 扩展运行在浏览器沙箱中，无法直接读写本地文件系统（如 `/tmp`）。剪贴板是系统级共享资源，Chrome 扩展和本地脚本都能访问，是最简洁的跨环境数据传递方式。

### 为什么 /capture 不做整理？

把整理工作交给 Claude Code，让 /capture 只做「搬运」，可以最小化 Shortcut 的 API 消耗和执行时间，用户体验更流畅。

---

## 🗺 Roadmap

- [ ] 支持 Raycast 快捷键触发（替代终端手动执行）
- [ ] 支持批量处理多篇文章
- [ ] 自动生成笔记间的 Backlinks
- [ ] 每周自动生成复盘笔记

---

## 🙋 作者

前端开发者，探索 AI 工具链与个人知识管理的结合。

---

## 📄 License

MIT