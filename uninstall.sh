#!/bin/bash

# Claude Multi-Agent System - 卸载脚本

echo "🗑️  卸载 Claude Multi-Agent System"
echo "=================================="
echo ""

# 删除脚本
rm -f "$HOME/.claude/scripts/multi-agent.sh"
echo "✓ 已删除主脚本"

# 删除别名（从各种 shell 配置文件中）
for rc in "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.profile"; do
    if [ -f "$rc" ]; then
        # 删除相关行
        sed -i '' '/# Claude Multi-Agent/d' "$rc" 2>/dev/null || \
        sed -i '/# Claude Multi-Agent/d' "$rc" 2>/dev/null
        sed -i '' '/alias claude-agents/d' "$rc" 2>/dev/null || \
        sed -i '/alias claude-agents/d' "$rc" 2>/dev/null
    fi
done
echo "✓ 已删除别名配置"

# 询问是否删除 tmux 配置
read -p "是否删除 tmux 配置？(y/N) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    # 从 .tmux.conf 中删除相关配置
    if [ -f "$HOME/.tmux.conf" ]; then
        sed -i '' '/# Claude Multi-Agent/,/# ===/d' "$HOME/.tmux.conf" 2>/dev/null || \
        sed -i '/# Claude Multi-Agent/,/# ===/d' "$HOME/.tmux.conf" 2>/dev/null
    fi
    echo "✓ 已删除 tmux 配置"
fi

# 杀死所有运行中的 agent 会话
tmux list-sessions 2>/dev/null | grep "claude-agents" | cut -d: -f1 | while read s; do
    tmux kill-session -t "$s" 2>/dev/null
done
echo "✓ 已停止所有运行中的会话"

echo ""
echo "✅ 卸载完成"
