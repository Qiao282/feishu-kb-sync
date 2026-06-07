---
name: feishu-kb-sync
version: 3.0.0
description: >
  飞书知识库画板同步 — 从零搭建到日常使用。
  安装 CLI → 创建应用 → 建表格 → 建画板 → 同步。
  触发词：同步、搭建知识库、帮我设置飞书同步。
---

# 飞书知识库画板同步

## 两种模式

| 触发词 | 模式 | 说明 |
|------|------|------|
| "搭建知识库" / "帮我设置" | **首次搭建** | 走完整 Setup → Sync |
| "同步" | **日常同步** | 跳过 Setup，直接 Sync |

---

# 第一部分：首次搭建 (Setup)

当用户说"搭建知识库""帮我设置飞书同步"或任何表示从零开始的意图时，逐步执行。

## S1. 检查环境

```bash
node --version    # 需要 v16+
npm --version
```

若未安装 Node.js → 提示用户访问 https://nodejs.org 下载 LTS 版本。

## S2. 安装飞书 CLI

```bash
npx @larksuite/cli@latest install
```

安装完成后验证：
```bash
lark-cli --version
```

若提示 `command not found`，关闭终端重新打开，或手动添加 `~/.lark-cli/bin` 到 PATH。

## S3. 登录飞书

```bash
lark-cli auth login --recommend
```
运行后终端会显示授权链接，复制到浏览器打开并完成授权。

若提示未配置应用，先运行：
```bash
lark-cli config init --new
```
此命令会自动在浏览器中创建飞书应用，无需手动去开放平台操作。

验证：
```bash
lark-cli auth status
```

## S4. 创建多维表格

**S4a.** 在飞书中新建多维表格，或告诉用户去飞书新建。

**S4b.** 确保表格包含以下字段（通过 API 创建或提示用户手动在飞书界面添加）：

| 字段名 | 类型 | 说明 |
|------|------|------|
| 想法内容 | 文本 | 记录想法/知识 |
| 标签 | 多选 | 分类标签 |
| 链接 | 链接 | 可选的参考链接 |
| 是否需要ai处理 | 勾选框 | ✅ 勾选后才纳入同步 |
| 日期 | 创建日期 | 自动生成 |

> **关键**：「是否需要ai处理」字段决定了哪些记录参与同步。未勾选的记录会在同步时被跳过。

如果表格已存在，用 `lark-cli base +field-list` 检查字段，缺失的自动补建：
```bash
# 文本字段
lark-cli base +field-create --base-token <T> --table-id <T> --json '{"name":"想法内容","type":"text"}' --as user
# 多选标签
lark-cli base +field-create --base-token <T> --table-id <T> --json '{"name":"标签","type":"select","property":{"options":[]}}' --as user
# 链接字段
lark-cli base +field-create --base-token <T> --table-id <T> --json '{"name":"链接","type":"url"}' --as user
# 勾选框
lark-cli base +field-create --base-token <T> --table-id <T> --json '{"name":"是否需要ai处理","type":"checkbox"}' --as user
# 创建日期（自动，无需手动创建）
```

**S4c.** 记录 base_token 和 table_id。

## S5. 创建画板文档

**S5a.** 创建文档：
```bash
lark-cli docs +create --title "知识库画板" --as user --markdown "# 知识库画板"
```
记录返回的 `doc_id` 和 `doc_url`。

**S5b.** 创建「概览」画板（至少需要一个）：
```bash
lark-cli docs +update --api-version v2 --doc <DOC_ID> --command append --content '<whiteboard type="blank"></whiteboard>' --as user
```
记录返回的 `block_token`，作为「概览」画板。

## S6. 保存配置

创建配置文件 `~/.lark-cli/sync/tag-boards.json`：
```json
{
  "base_token": "<S4c记录的值>",
  "table_id": "<S4c记录的值>",
  "doc_url": "<S5a的doc_url>",
  "doc_id": "<S5a的doc_id>",
  "boards": {
    "概览": "<S5b的block_token>"
  }
}
```

## S7. 完成搭建

告诉用户：
> 搭建完成！以后在表格里添加记录，跟我说"同步"即可。
> 现在要添加第一条记录试试吗？

---

# 第二部分：日常同步 (Sync)

当用户说"同步"时执行。

## 流程总览

```
读取表格 → 智能打标签 → 按标签分组 → 管理画板 → 生成DSL → 上传 → 逻辑梳理
```

## ① 读取数据并过滤

```bash
lark-cli base +record-list --base-token <T> --table-id <T> --as user
```

**只处理**「是否需要ai处理」字段为 `true`（已勾选）的记录。未勾选的记录直接跳过，不参与打标签、不参与画板生成。

> 用户可以在表格中先记录想法草稿，确认成熟后再勾选 ✅ 纳入同步。

## ② 智能打标签

对「标签」字段为空的每条记录，分析「想法内容」文本，自动匹配最合适的标签：

- 已有标签能匹配 → 直接分配
- 需要新标签 → 创建新标签选项 → 分配
- 如果记录有「链接」字段且想法内容为空 → 用 WebFetch 抓取链接内容，提取摘要写入想法内容，同时分析打标签

```bash
lark-cli base +record-upsert --base-token <T> --table-id <T> --record-id <ID> --json '{"标签":["标签名"]}' --as user
```

## ③ 识别提醒事件

扫描每条记录的「想法内容」，判断是否包含时间提醒意图。匹配以下模式：

| 模式 | 示例 |
|------|------|
| 相对时间 + 动作 | "明天下午3点开会"、"下周五前交报告" |
| 绝对日期 + 动作 | "6月10日产品发布"、"12月25日年终总结" |
| 循环提醒 | "每周一早上站会"、"每月1号复盘" |

**如果「是否需要ai处理」未勾选**：
- 提取时间 + 动作内容 → 创建飞书日历提醒：
  ```bash
  lark-cli calendar +event-create --summary "动作摘要" \
    --start-time "2026-06-10T15:00:00+08:00" \
    --end-time "2026-06-10T16:00:00+08:00" \
    --description "来自知识库提醒" --as user
  ```
- 不参与画板生成，跳过后续步骤。

**如果「是否需要ai处理」已勾选**：
- 创建日历提醒（同上）
- 自动打标签为「时间线」（如尚未打标）
- 纳入「时间线」画板，后续步骤正常处理。

## ④ 管理画板

对比「有记录的标签」和「已有画板的标签」：

- **缺画板** → 创建：
  ```bash
  lark-cli docs +update --api-version v2 --doc <doc_id> --command append --content '<whiteboard type="blank"></whiteboard>' --as user
  ```
- **空画板** → 该标签下无记录但有画板 → 删除：
  ```bash
  lark-cli docs +update --api-version v2 --doc <doc_id> --command block_delete --block-id <block_id> --as user
  ```

## ⑤ 生成 DSL 图表

### 图表类型选择
- 含明确先后步骤 → Dagre 流程图 (`layout: "dagre"`, `rankdir: "LR"`)
- 时间线/提醒事件 → 里程碑图 (`layout: "horizontal"`, 节点按时间从左到右排列)
- 并列概念/分类 → Flex 卡片布局 (`layout: "horizontal"`)
- 单条记录 → 简洁单卡片

### 咖色系配色（严格使用，不自创色值）

| 层级 | fillColor | borderColor | 用途 |
|------|-----------|-------------|------|
| 底色 | `#FDF6F0` | `#B8956A` | 最外层 frame |
| 分组1 | `#EFE3D5` | `#A0826D` | 第一组容器 |
| 分组2 | `#E8D9C5` | `#B8956A` | 第二组容器 |
| 分组3 | `#F0E0CE` | `#C4A882` | 第三组容器 |
| 内卡片 | `#FFFFFF` | 跟随所属分组 | 分组内条目 |
| 文字 | `#5C3A21`（字号 15-18px，加粗） | — | 所有文字 |

### Dagre 流程图骨架
```json
{"version":2,"nodes":[{"type":"frame","id":"root","x":40,"y":40,"layout":"dagre","width":"fit-content","height":"fit-content","padding":56,"fillColor":"#FDF6F0","borderColor":"#A0826D","borderWidth":2,"borderRadius":12,"layoutOptions":{"rankdir":"LR","nodesep":36,"ranksep":64,"edges":[["a","b"]]},"children":[
  {"type":"ellipse","id":"a","width":140,"height":60,"fillColor":"#EFE3D5","borderColor":"#A0826D","borderWidth":2,"text":"起点","fontSize":16,"textColor":"#5C3A21","fontWeight":"bold"},
  {"type":"rect","id":"b","width":140,"height":60,"fillColor":"#FDF6F0","borderColor":"#B8956A","borderWidth":2,"borderRadius":8,"text":"步骤","fontSize":16,"textColor":"#5C3A21","fontWeight":"bold"}
]}]}
```

### Flex 卡片骨架
```json
{"version":2,"nodes":[{"type":"frame","id":"root","x":40,"y":40,"layout":"horizontal","gap":28,"width":"fit-content","height":"fit-content","padding":44,"fillColor":"#FDF6F0","borderColor":"#B8956A","borderWidth":2,"borderRadius":12,"children":[
  {"type":"frame","layout":"vertical","gap":14,"padding":24,"width":220,"height":"fit-content","fillColor":"#EFE3D5","borderColor":"#A0826D","borderWidth":2,"borderRadius":10,"children":[
    {"type":"text","text":"标题","fontSize":18,"fontWeight":"bold","textColor":"#5C3A21"},
    {"type":"rect","width":"fill-container","height":44,"fillColor":"#FFFFFF","borderColor":"#A0826D","borderWidth":1,"borderRadius":6,"text":"条目","fontSize":15,"textColor":"#5C3A21"}
  ]}
]}]}
```

## ⑥ 渲染上传

```bash
mkdir -p ~/Desktop/diagrams/$(date +%Y-%m-%dT%H%M%S)/
cd <dir>
npx -y @larksuite/whiteboard-cli@^0.2.11 -i diagram.json --to openapi --format json \
  | lark-cli whiteboard +update --whiteboard-token <BOARD_TOKEN> \
      --source - --input_format raw \
      --idempotent-token "$(date +%Y%m%d%H%M%S)-sync" \
      --as user --overwrite
```

## ⑦ 逻辑梳理

上传完成后，用自然语言输出：

1. **各标签概览** — 每个标签的主题、记录数、内容摘要
2. **逻辑链条** — 标签内/标签间的先后、因果、层级关系
3. **盲区发现** — 缺少的视角、矛盾的记录、单薄的标签
4. **建议方向** — 可以补充的新标签、可深入的主题

## ⑧ 更新配置

同步 `tag-boards.json` 中 boards 字段（新增/删除标签对应的画板 token）。

---

# 附录：注意事项

- DSL 节点的 `text` 属性直接写在图形对象上，**不要**用 text 子节点
- `--idempotent-token` 必须 ≥ 10 字符
- 优先用 `lark-cli base +record-upsert` 更新记录，不直接调原始 API
- 链接抓取优先用 WebFetch 的 Jina 模式；反爬站点提示用户手动复制内容
- 每次同步后必须更新 `~/.lark-cli/sync/tag-boards.json`
