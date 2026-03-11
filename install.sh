#!/bin/bash

# Claude Multi-Agent System - 一键安装脚本
# 使用方法: ./install.sh

set -e

echo "🚀 Claude Multi-Agent System 安装程序"
echo "======================================"
echo ""

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 检查依赖
check_dependencies() {
    echo "📋 检查依赖..."

    if ! command -v tmux &> /dev/null; then
        echo -e "${YELLOW}tmux 未安装${NC}"
        if [[ "$OSTYPE" == "darwin"* ]]; then
            echo "正在安装 tmux..."
            brew install tmux
        else
            echo "请先安装 tmux"
            exit 1
        fi
    else
        echo -e "${GREEN}✓ tmux 已安装${NC}"
    fi

    echo ""
}

# 创建目录结构
create_directories() {
    echo "📁 创建目录结构..."
    mkdir -p "$HOME/.claude/scripts"
    echo -e "${GREEN}✓ 目录创建完成${NC}"
    echo ""
}

# 安装主脚本
install_main_script() {
    echo "📦 安装主脚本..."

    cat > "$HOME/.claude/scripts/multi-agent.sh" << 'MAINSCRIPT'
#!/bin/bash

# Multi-Agent Claude Launcher
# 使用 tmux 创建 6 个协同工作的 Claude 实例

CURRENT_DIR=$(pwd)
PROJECT_NAME=$(basename "$CURRENT_DIR")
SESSION_NAME="claude-agents-$PROJECT_NAME"
AGENTS_DIR="$CURRENT_DIR/.agents"

if [ -n "$TMUX" ]; then
    echo "⚠️  请先退出当前 tmux 会话 (Ctrl+a d)"
    exit 1
fi

if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
    echo "会话已存在，正在连接..."
    tmux attach -t "$SESSION_NAME"
    exit 0
fi

echo "🚀 正在创建多 Agent 协同工作会话..."
echo "📁 项目目录: $CURRENT_DIR"
echo ""

# 创建共享目录
    cat > "$HOME/.claude/scripts/multi-agent.sh" << 'MAINSCRIPT'
#!/bin/bash

# Multi-Agent Claude Launcher
# 使用 tmux 创建 6 个协同工作的 Claude 实例

CURRENT_DIR=$(pwd)
PROJECT_NAME=$(basename "$CURRENT_DIR")
SESSION_NAME="claude-agents-$PROJECT_NAME"
AGENTS_DIR="$CURRENT_DIR/.agents"

if [ -n "$TMUX" ]; then
    echo "⚠️  请先退出当前 tmux 会话 (Ctrl+a d)"
    exit 1
fi

if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
    echo "会话已存在，正在连接..."
    tmux attach -t "$SESSION_NAME"
    exit 0
fi

echo "🚀 正在创建多 Agent 协同工作会话..."
echo "📁 项目目录: $CURRENT_DIR"
echo ""

# 创建共享目录
mkdir -p "$AGENTS_DIR"/{tasks,results,status}

# 创建发送消息脚本
cat > "$AGENTS_DIR/send.sh" << 'SENDEOF'
#!/bin/bash
# 发送消息给指定 agent
# 用法:
#   ./send.sh <目标> "<消息>"
#   ./send.sh <目标> -f <文件路径>
#   cat file.txt | ./send.sh <目标>

SESSION=$(tmux list-sessions 2>/dev/null | grep "claude-agents" | head -1 | cut -d: -f1)
[ -z "$SESSION" ] && echo "❌ 未找到会话" && exit 1

TARGET=$1
shift
TIME=$(date '+%H:%M:%S')

# pane 编号映射
case $TARGET in
    manager) PANE=0 ;;
    task) PANE=1 ;;
    review) PANE=2 ;;
    ui) PANE=3 ;;
    frontend) PANE=4 ;;
    backend) PANE=5 ;;
    *) echo "❌ 未知: $TARGET (可用: manager,task,ui,frontend,backend,review)"; exit 1 ;;
esac

# 获取消息内容
if [ "$1" = "-f" ] && [ -n "$2" ]; then
    # 从文件读取
    MSG=$(cat "$2")
elif [ -z "$1" ] && [ ! -t 0 ]; then
    # 从管道读取
    MSG=$(cat)
else
    # 直接参数
    MSG="$*"
fi

[ -z "$MSG" ] && echo "❌ 消息为空" && exit 1

# 发送消息 - 逐行发送以避免转义问题
echo "$MSG" | while IFS= read -r line; do
    tmux send-keys -t "$SESSION:1.$PANE" -- "$line"
done

# 最后发送回车
tmux send-keys -t "$SESSION:1.$PANE" Enter

echo "✅ [$TIME] 已发送给 $TARGET ($(echo "$MSG" | wc -l) 行)"
SENDEOF
chmod +x "$AGENTS_DIR/send.sh"

# 创建任务脚本
cat > "$AGENTS_DIR/task.sh" << 'EOF'
#!/bin/bash
SESSION=$(tmux list-sessions 2>/dev/null | grep "claude-agents" | head -1 | cut -d: -f1)
[ -z "$SESSION" ] && echo "❌ 未找到会话" && exit 1

AGENT=$1; TASK=$2; TIME=$(date '+%H:%M:%S')
TASK_ID="task_$(date +%Y%m%d_%H%M%S)"

case $AGENT in
    manager) PANE=0 ;; task) PANE=1 ;; review) PANE=2 ;;
    ui) PANE=3 ;; frontend) PANE=4 ;; backend) PANE=5 ;;
    *) echo "❌ 未知: $AGENT"; exit 1 ;;
esac

echo "# $TASK_ID\n- 分配给: $AGENT\n- 时间: $TIME\n- 状态: pending\n\n## 任务\n$TASK" > "$(dirname "$0")/tasks/${TASK_ID}.md"

tmux send-keys -t "$SESSION:1.$PANE" "[新任务] $TASK\n\n任务ID: $TASK_ID\n完成后运行: .agents/complete.sh $TASK_ID" Enter
echo "✅ [$TIME] 任务已分配给 $AGENT (ID: $TASK_ID)"
EOF
chmod +x "$AGENTS_DIR/task.sh"

# 创建完成脚本
cat > "$AGENTS_DIR/complete.sh" << 'EOF'
#!/bin/bash
TASK_ID=$1; TASK_DIR="$(dirname "$0")/tasks"
if [ -f "$TASK_DIR/${TASK_ID}.md" ]; then
    sed -i '' 's/状态: pending/状态: completed/' "$TASK_DIR/${TASK_ID}.md" 2>/dev/null || \
    sed -i 's/状态: pending/状态: completed/' "$TASK_DIR/${TASK_ID}.md"
    echo "✅ 任务 $TASK_ID 已完成"
else
    echo "❌ 任务不存在"
fi
EOF
chmod +x "$AGENTS_DIR/complete.sh"

echo "⏳ 正在启动 6 个 Claude 实例..."
echo ""

# 创建会话
tmux new-session -d -s "$SESSION_NAME" -x 240 -y 60

# === 新布局 ===
# ┌─────────────────┬─────────────────┬─────────────────┐
# │                 │  task-agent     │  review-agent   │
# │                 ├─────────────────┼─────────────────┤
# │  manager-agent  │  ui-agent       │  frontend-agent │
# │                 ├─────────────────┼─────────────────┤
# │                 │  backend-agent  │  (空白终端)     │
# └─────────────────┴─────────────────┴─────────────────┘

# 第一步：左右分割
tmux split-window -h -t "$SESSION_NAME:0.0"

# 第二步：右侧上下分割成 3 行
tmux split-window -v -t "$SESSION_NAME:0.1"
tmux split-window -v -t "$SESSION_NAME:0.2"

# 第三步：每行左右分割
tmux split-window -h -t "$SESSION_NAME:0.1"   # 第一行：task + review
tmux split-window -h -t "$SESSION_NAME:0.3"   # 第二行：ui + frontend
tmux split-window -h -t "$SESSION_NAME:0.5"   # 第三行：backend + 空白

# 设置 pane 标题
# pane 0 = manager, pane 1 = task, pane 2 = review
# pane 3 = ui, pane 4 = frontend, pane 5 = backend, pane 6 = 空白
tmux select-pane -t "$SESSION_NAME:0.0" -T "manager-agent"
tmux select-pane -t "$SESSION_NAME:0.1" -T "task-agent"
tmux select-pane -t "$SESSION_NAME:0.2" -T "review-agent"
tmux select-pane -t "$SESSION_NAME:0.3" -T "ui-agent"
tmux select-pane -t "$SESSION_NAME:0.4" -T "frontend-agent"
tmux select-pane -t "$SESSION_NAME:0.5" -T "backend-agent"
tmux select-pane -t "$SESSION_NAME:0.6" -T "terminal"

# 调整布局：让左侧 manager 更宽
tmux resize-pane -t "$SESSION_NAME:0.0" -x 80

# Agent 启动函数
start_agent() {
    local pane=$1
    local name=$2
    local role=$3

    echo "  启动 $name..."
    tmux send-keys -t "$SESSION_NAME:0.$pane" "cd '$CURRENT_DIR'" Enter
    sleep 0.3
    tmux send-keys -t "$SESSION_NAME:0.$pane" "claude" Enter
    sleep 7

    local prompt="你是 $name。

## 你的角色
$role

## 当前项目
目录: $CURRENT_DIR

## 通信命令
发送消息: .agents/send.sh <目标> \"<消息>\"
分配任务: .agents/task.sh <目标> \"<任务>\"
标记完成: .agents/complete.sh <任务ID>
查看任务: ls .agents/tasks/

目标可以是: manager, task, ui, frontend, backend, review

请回复确认你已准备好。"

    tmux send-keys -t "$SESSION_NAME:0.$pane" "$prompt" Enter
    sleep 0.5
}

# 角色定义

# 工作流程：
# 用户 → manager → task → ui/frontend/backend → review → task(验收) → manager → 用户

MANAGER_ROLE='项目总协调者（只协调，不执行代码）。

📋 工作流程：
1. 接收用户需求 → 转发给 task-agent（.agents/send.sh task "需求"）
2. 等待 task-agent 的验收通过通知
3. 汇总结果汇报给用户

🚫 禁止：
- 不要分解任务（这是 task-agent 的工作）
- 不要分配任务给 ui/frontend/backend（只能发给 task-agent）
- 不要写代码'

TASK_ROLE='任务规划与验收专家。

📋 工作流程：
1. 接收 manager-agent 转发的需求
2. 分解为具体任务，分配给执行 agent：
   - UI 设计 → .agents/send.sh ui "任务"
   - 前端开发 → .agents/send.sh frontend "任务"
   - 后端开发 → .agents/send.sh backend "任务"
3. 等待 review-agent 的审核通过通知
4. 验收通过后，通知 manager-agent：.agents/send.sh manager "任务完成：xxx"

⚡ 这是你的核心工作！每次收到需求都要主动分解和分配！'

UI_ROLE='UI/UX 设计专家。

📋 工作流程：
1. 接收设计任务
2. 完成设计后通知 frontend：.agents/send.sh frontend "设计完成：xxx"
3. 等待审核反馈'

FRONTEND_ROLE='前端开发专家。

📋 工作流程：
1. 接收前端任务（可能来自 ui 或 task）
2. 实现代码
3. 完成后请求审核：.agents/send.sh review "请审核：前端 xxx 功能"
4. 如果审核未通过 → 修改后重新提交审核
5. 如果审核通过 → 等待（review 会通知 task）'

BACKEND_ROLE='后端开发专家。

📋 工作流程：
1. 接收后端任务
2. 实现 API 和数据库
3. 完成后请求审核：.agents/send.sh review "请审核：后端 xxx 功能"
4. 如果审核未通过 → 修改后重新提交审核
5. 如果审核通过 → 等待（review 会通知 task）'

REVIEW_ROLE='代码审核专家。

📋 工作流程：
1. 接收审核请求（来自 frontend 或 backend）
2. 审核代码
3. 如果有问题：
   - 通知原执行者修改：.agents/send.sh frontend/backend "请修改：具体问题..."
4. 如果审核通过：
   - 通知 task-agent 验收：.agents/send.sh task "审核通过：xxx 功能"

🚫 不要通知 manager，只通知 task-agent！'

# 启动所有 agent
# pane: 0=manager, 1=task, 2=review, 3=ui, 4=frontend, 5=backend
echo ""
start_agent 0 "manager-agent" "$MANAGER_ROLE"
start_agent 1 "task-agent" "$TASK_ROLE"
start_agent 2 "review-agent" "$REVIEW_ROLE"
start_agent 3 "ui-agent" "$UI_ROLE"
start_agent 4 "frontend-agent" "$FRONTEND_ROLE"
start_agent 5 "backend-agent" "$BACKEND_ROLE"

# 身份验证函数
verify_agents() {
    echo ""
    echo "🔍 正在验证 Agent 身份..."

    local pane_titles=$(tmux list-panes -t "$SESSION_NAME:0" -F "#{pane_index}:#{pane_title}")
    local expected_titles=("0:manager-agent" "1:task-agent" "2:review-agent" "3:ui-agent" "4:frontend-agent" "5:backend-agent")
    local all_correct=true

    for expected in "${expected_titles[@]}"; do
        if ! echo "$pane_titles" | grep -q "^$expected"; then
            echo "  ⚠️  $expected 不匹配"
            all_correct=false
        fi
    done

    if $all_correct; then
        echo "  ✅ 所有 Agent 身份验证通过"
    else
        echo ""
        echo "  ⚠️  身份验证失败，正在修复..."
        tmux select-pane -t "$SESSION_NAME:0.0" -T "manager-agent"
        tmux select-pane -t "$SESSION_NAME:0.1" -T "task-agent"
        tmux select-pane -t "$SESSION_NAME:0.2" -T "review-agent"
        tmux select-pane -t "$SESSION_NAME:0.3" -T "ui-agent"
        tmux select-pane -t "$SESSION_NAME:0.4" -T "frontend-agent"
        tmux select-pane -t "$SESSION_NAME:0.5" -T "backend-agent"
        echo "  ✅ 已修复 pane 标题"
    fi

    echo ""
    echo "📋 当前布局："
    tmux list-panes -t "$SESSION_NAME:0" -F "  #{pane_index}: #{pane_title}"
}

# 执行验证
verify_agents

echo ""
echo "✅ 多 Agent 协同会话创建成功！"
echo ""
echo "┌─────────────────┬─────────────────┬─────────────────┐"
echo "│                 │ task-agent      │ review-agent    │"
echo "│                 ├─────────────────┼─────────────────┤"
echo "│ manager-agent   │ ui-agent        │ frontend-agent  │"
echo "│  (总协调)       ├─────────────────┼─────────────────┤"
echo "│                 │ backend-agent   │ (终端)          │"
echo "└─────────────────┴─────────────────┴─────────────────┘"
echo ""
echo "📁 共享目录: $AGENTS_DIR"
echo "   send.sh  - 发送消息: .agents/send.sh <目标> \"消息\""
echo "   task.sh  - 分配任务: .agents/task.sh <目标> \"任务\""
echo ""
echo "快捷键: Ctrl+a 方向键 切换 | Ctrl+a d 退出"
echo "关闭: tmux kill-session -t $SESSION_NAME"
echo ""

tmux attach -t "$SESSION_NAME"
MAINSCRIPT

    chmod +x "$HOME/.claude/scripts/multi-agent.sh"
    echo -e "${GREEN}✓ 主脚本安装完成${NC}"
    echo ""
}

# 配置 shell 别名
setup_alias() {
    echo "🔧 配置命令别名..."

    if [[ -n "$ZSH_VERSION" ]]; then
        SHELL_RC="$HOME/.zshrc"
    else
        SHELL_RC="$HOME/.bashrc"
    fi

    if ! grep -q "claude-agents" "$SHELL_RC" 2>/dev/null; then
        echo "" >> "$SHELL_RC"
        echo "# Claude Multi-Agent" >> "$SHELL_RC"
        echo "alias claude-agents='~/.claude/scripts/multi-agent.sh'" >> "$SHELL_RC"
        echo -e "${GREEN}✓ 别名已添加到 $SHELL_RC${NC}"
    else
        echo -e "${GREEN}✓ 别名已存在${NC}"
    fi
    echo ""
}

# 配置 tmux
setup_tmux() {
    echo "🖥️  配置 tmux..."

    TMUX_CONF="$HOME/.tmux.conf"

    if ! grep -q "set -g mouse on" "$TMUX_CONF" 2>/dev/null; then
        cat >> "$TMUX_CONF" << 'TMUXCONFIG'

# Claude Multi-Agent 配置
set -g mouse on
bind -T copy-mode-vi MouseDragEnd1Pane send -X copy-pipe-and-cancel "pbcopy"
bind -T copy-mode-vi v send -X begin-selection
bind -T copy-mode-vi y send -X copy-pipe-and-cancel "pbcopy"
TMUXCONFIG
        echo -e "${GREEN}✓ tmux 配置已添加${NC}"
    else
        echo -e "${GREEN}✓ tmux 已配置${NC}"
    fi
    echo ""
}

# 安装完成
print_success() {
    echo ""
    echo "======================================"
    echo -e "${GREEN}✅ 安装完成！${NC}"
    echo "======================================"
    echo ""
    echo "🚀 使用方法："
    echo ""
    echo "  1. 重新加载配置:"
    echo "     source ~/.zshrc  # 或 source ~/.bashrc"
    echo ""
    echo "  2. 进入项目目录并启动:"
    echo "     cd /path/to/project"
    echo "     claude-agents"
    echo ""
    echo "🎯 Agent 列表:"
    echo "  manager  - 总协调（不写代码）"
    echo "  task     - 任务规划"
    echo "  ui       - UI 设计"
    echo "  frontend - 前端开发"
    echo "  backend  - 后端开发"
    echo "  review   - 代码审核"
    echo ""
}

# 主流程
main() {
    check_dependencies
    create_directories
    install_main_script
    setup_alias
    setup_tmux
    print_success
}

main "$@"
