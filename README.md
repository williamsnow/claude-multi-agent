# Claude Multi-Agent System

一个基于 tmux 的多 Agent 协同工作系统，让 6 个 Claude 实例分工协作完成复杂任务。

## 快速安装

```bash
# 方法 1：下载后安装
curl -fsSL https://your-url/install.sh | bash

# 方法 2：直接运行
./install.sh
```

安装后重启终端或运行：
```bash
source ~/.zshrc  # 或 source ~/.bashrc
```

## 使用方法

```bash
# 1. 进入项目目录
cd /path/to/your/project

# 2. 启动多 Agent 系统
claude-agents

# 3. 在 manager-agent 中输入你的需求
```

## Agent 角色

| Agent | 职责 | 限制 |
|-------|------|------|
| manager | 总协调，分配任务，收集结果 | **不写代码** |
| task | 任务分解和分配 | |
| ui | UI/UX 设计 | |
| frontend | 前端开发 | |
| backend | 后端开发 | |
| review | 代码审核 | **问题通知执行者，不是 manager** |

## 通信命令

```bash
# 发送消息
.agents/send.sh <目标> "消息内容"

# 分配任务
.agents/task.sh <目标> "任务描述"

# 标记完成
.agents/complete.sh <task_id>
```

目标可以是：`manager`, `task`, `ui`, `frontend`, `backend`, `review`

## 工作流程

```
用户需求
  ↓
manager-agent（分配）
  ↓
task-agent（分解）
  ↓
┌──────────┬──────────┐
↓          ↓          ↓
ui-agent  frontend  backend
  ↓          ↓          ↓
  └──────────┼──────────┘
             ↓
      review-agent（审核）
       ↓          ↓
    有问题 → 返回执行者修改
    通过 → 通知 manager 完成
```

## 快捷键

- `Ctrl+a` + 方向键：切换 agent
- `Ctrl+a` + `d`：退出会话（保持运行）
- `Ctrl+a` + `[`：进入复制模式
- 鼠标拖拽：自动复制到系统剪贴板

## 依赖

- tmux
- Redis
- Claude CLI

## 卸载

```bash
./uninstall.sh
```

## 目录结构

启动后会在项目目录创建 `.agents/` 目录：

```
.agents/
├── send.sh      # 发送消息
├── task.sh      # 分配任务
├── complete.sh  # 标记完成
├── tasks/       # 任务文件
├── results/     # 结果文件
└── status/      # 状态文件
```

## 故障排除

**Q: 消息发送后对方没有收到**
- 检查 tmux 会话是否正常运行：`tmux list-sessions`
- 确保目标 agent 名称正确

**Q: Claude 启动太慢导致角色提示失败**
- 可以在脚本中调整 `sleep 7` 的时间

**Q: 如何重新启动**
```bash
tmux kill-session -t claude-agents-<项目名>
claude-agents
```
