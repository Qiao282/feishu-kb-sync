# 飞书知识库画板同步

> 在飞书多维表格记录想法，说"同步"，自动按标签分组、生成 DSL 画板、输出逻辑梳理。

## 30 秒快速开始

```bash
git clone https://github.com/YOUR_USERNAME/feishu-kb-sync.git
cd feishu-kb-sync
bash setup.sh
```

然后对 Claude Code 说：**"帮我搭建知识库"**

Claude 会引导你完成：安装 CLI → 创建飞书应用 → 建表格 → 建画板 → 全部自动配置。

## 你是新用户？

对 Claude Code 说：**"搭建知识库"**  
它会一步步带你走完：环境检查 → 装 CLI → 创建应用 → 建表格 → 建画板 → 保存配置。

## 你已搭建好？

对 Claude Code 说：**"同步"**  
它会自动：读表格 → 打标签 → 分组 → 生成画板 → 逻辑梳理。

## 你需要的

| 项目 | 怎么获取 |
|------|------|
| Node.js v16+ | https://nodejs.org 下载安装 |
| 飞书账号 | 注册飞书 |
| 飞书开放平台应用 | open.feishu.cn 创建（Claude 会指导你） |

## 工作流程

```
"同步"
  → ① 读取表格，只处理「是否需要ai处理」已勾选的记录
  → ② 无标签记录 → AI 分析 → 自动打标签
  → ③ 识别提醒 → 自动创建飞书日历事件
  → ④ 按标签分组（含「时间线」标签），新标签自动建画板，空标签自动删画板
  → ④ 生成 DSL 图表（Dagre 流程 / Flex 卡片，咖色系）
  → ⑤ 上传飞书画板
  → ⑥ 输出逻辑梳理报告
```

## 项目结构

```
├── SKILL.md          # 核心：Claude Code 的行为手册
├── README.md         # 本文件
├── setup.sh          # 一键安装脚本
├── config.example.json  # 配置文件模板
├── templates/        # DSL 图表模板
│   ├── flowchart.json
│   └── cards.json
└── .claude-plugin/
    └── marketplace.json
```

## 配色定制

编辑 SKILL.md 中「咖色系配色」表格的色值即可换色系。

## 许可

MIT
