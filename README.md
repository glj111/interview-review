# Interview Review — 开发岗面试复盘助手

一款跨 IDE 的 AI Skill，用来整理开发岗位的面试问题，逐题分析候选人的实际回答，并给出更好的回答、可能追问和相关知识。

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Claude Code](https://img.shields.io/badge/Claude_Code-Skill-orange.svg)](https://claude.ai/code)
[![Trae IDE](https://img.shields.io/badge/Trae_IDE-Skill-blueviolet.svg)](https://www.trae.ai)
[![Cursor](https://img.shields.io/badge/Cursor-Rule-black.svg)](https://www.cursor.com)
[![Codex](https://img.shields.io/badge/OpenAI_Codex-Skill-10A37F.svg)](https://openai.com/codex/)

## 核心流程

```text
读取面试记录
  -> 整理完整问题列表
  -> 逐个还原问题和候选人回答
  -> 判断回答是否正确、具体缺什么
  -> 给出适合口述的推荐回答
  -> 补充可能追问及回答要点
  -> 列出需要掌握的相关知识
  -> 写入一个完整 Markdown 报告
```

输出以实用为主，不生成星级、数字评分、置信度表、知识图谱或形式化行动计划。

支持直接粘贴文本，或读取 `.txt`、`.md`、`.pdf` 面试记录。PDF 内容由宿主环境提取；扫描版 PDF 需要 OCR。本 Skill 不包含独立的 PDF/OCR 引擎或数据库，但会使用宿主的文件工具生成一个完整 Markdown 报告。

## 5 分钟快速开始

### 1. 获取 Skill 仓库

```bash
git clone https://github.com/glj111/interview-review.git
cd interview-review
```

安装脚本在这个 Skill 仓库中运行，`Destination` / `-d` 指向你真正要使用面试复盘功能的目标项目。省略目标目录时，默认安装到当前目录。

### 2. Codex 跨项目安装（推荐）

只需要在当前用户的所有 Codex 项目中使用时，安装为用户级全局 Skill：

```powershell
pwsh -File .\install.ps1 -Ide codex -Scope User -Force
```

Windows PowerShell 5.1：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\install.ps1 `
  -Ide codex `
  -Scope User `
  -Force
```

macOS / Linux：

```bash
bash install.sh -i codex --scope user -f
```

默认会生成：

```text
~/.agents/skills/interview-review/SKILL.md
```

安装后，在任意项目中新开 Codex 会话，都可以使用 `$interview-review`。`User` 作用域当前只支持 Codex；其他 IDE 继续使用下面的项目级安装。

### 3. 安装到指定项目

例如，把 Codex、Cursor 和 GitHub Copilot 规则安装到 `D:\projects\my-interview`：

```powershell
pwsh -File .\install.ps1 `
  -Ide codex,cursor,github `
  -Destination D:\projects\my-interview `
  -Force
```

macOS / Linux：

```bash
bash install.sh \
  -i codex,cursor,github \
  -d /path/to/my-interview \
  -f
```

只使用一个 IDE 时，把 `-Ide` / `-i` 后面的值改成对应名称，例如 `codex`、`trae` 或 `cline`。使用 `all` 会生成全部宿主文件。

### 4. 打开目标项目

安装后应在 IDE 中打开 `Destination` 指定的目标项目，而不是只打开 Skill 仓库。已经打开目标项目时，刷新项目规则、重新加载窗口或新建聊天，让宿主重新扫描刚生成的 Skill/Rule。

### 5. 发起复盘

Codex 可以显式调用：

```text
$interview-review 请读取 ./interview-notes.md 并进行面试复盘
```

所有宿主都可以使用自然语言请求：

```text
请使用 interview-review 读取 ./interview-notes.md 并进行面试复盘
```

也可以直接粘贴面试记录。Skill 会把完整复盘写入一个 `.md` 文件；聊天中只返回报告路径和识别的问题数量。报告正文以独立的 `## 问题列表` 开头，然后按照 `Q1`、`Q2`、`Q3` 的顺序逐题分析。

## 输出效果

聊天中的最终回复保持简短：

```text
复盘已完成，共识别 18 个问题。
报告：D:\interviews\frontend-interview-review-20260905-201530.md
```

完整内容写入报告文件：

```markdown
# 面试复盘

## 问题列表

1. Q1 [概念理解] JavaScript Event Loop 的执行机制
2. Q2 [概念理解] Promise 和 setTimeout 谁先执行？
3. Q3 [项目经验] 项目中如何做首屏性能优化？

### Q1 JavaScript Event Loop

**原问题**
> 请介绍 JavaScript Event Loop，Promise 和 setTimeout 谁先执行？

**你的回答**
JavaScript 是单线程的。Promise 是微任务，所以会比 setTimeout 先执行。

**判断**
基本可以。执行顺序正确，但事件循环过程解释得不完整。

**存在的问题**
- 没有说明当前 task 结束后会先清空 microtask queue。
- 没有说明浏览器渲染机会和不同宿主环境的差异。

**推荐回答**
> JavaScript 首先执行当前调用栈中的同步代码。Promise 回调进入
> microtask queue，setTimeout 回调会进入后续 task。当前 task 完成后，
> 运行时先处理 microtasks，再进入后续 task，所以 Promise 回调通常先执行。

**可能的继续追问**
1. microtask 中不断创建新的 microtask 会怎样？
   - 回答要点：microtask queue 可能长时间无法清空，延迟渲染和其他任务。

**相关知识**
- Microtask checkpoint：一次 task 完成后集中处理微任务的阶段。
- Node.js Event Loop：与浏览器的任务调度模型存在差异。
```

问题列表会作为报告顶部的独立完整索引。所有实际主问题和追问都按出现顺序使用 `Q1`、`Q2`、`Q3` 连续编号，不使用嵌套编号；预测性的“可能追问”只放在对应题目的分析中，不进入顶部列表。

## 报告文件与完整性

- 每次复盘只生成一个完整 Markdown 文件，不按问题批次向用户交付。
- 用户指定输出路径时使用该路径。
- 输入来自文件时，默认在源文件所在的可写目录生成 `<源文件名>-interview-review-<时间戳>.md`。
- 输入来自聊天粘贴时，默认在当前工作目录生成 `interview-review-<时间戳>.md`。
- 默认不覆盖旧报告；时间戳用于保留多次复盘结果。
- 报告很长时，宿主可以在后台多次写入同一个文件，但会自主处理到全部问题完成，不要求用户发送“继续”。
- 完成前会检查顶部问题列表和逐题章节一一对应，避免只生成前几个问题。
- 如果多道题反复出现相同缺陷，报告末尾最多补充 3 条共性问题。

## 安装

Canonical 源文件为 `skills/interview-review/SKILL.md`。安装器负责转换不同宿主需要的 frontmatter。

### Windows

```powershell
# 默认安装到 Claude Code 和 Trae
pwsh -File .\install.ps1

# 安装到所有宿主
pwsh -File .\install.ps1 -Ide all -Force

# 指定多个宿主
pwsh -File .\install.ps1 -Ide claude,cursor,codex -Force

# 把 Codex Skill 安装到当前用户，供所有项目使用
pwsh -File .\install.ps1 -Ide codex -Scope User -Force
```

使用 Windows PowerShell 5.1 或遇到执行策略限制时：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -Ide all -Force
```

### macOS / Linux

```bash
bash install.sh
bash install.sh -i all -f
bash install.sh -i claude,cursor,codex -f
bash install.sh -i codex --scope user -f
```

两个安装器都支持把内容写入其他项目：

```powershell
pwsh -File .\install.ps1 -Ide codex,github -Destination D:\path\to\project -Force
```

```bash
bash install.sh -i codex,github -d /path/to/project -f
```

### 不同 IDE 的安装和触发

| 宿主 | `-Ide` / `-i` | 生成位置 | 安装后的使用方式 |
|---|---|---|---|
| OpenAI Codex | `codex` | `.agents/skills/interview-review/SKILL.md` | 新开会话后使用 `$interview-review ...`，也可直接提出面试复盘请求 |
| Claude Code | `claude` | `.claude/skills/interview-review/SKILL.md` | 新开聊天，明确要求使用 `interview-review` 复盘记录 |
| Trae | `trae` | `.trae/skills/interview-review/SKILL.md` | 刷新 Skills 或新开聊天后提出面试复盘请求 |
| Cursor | `cursor` | `.cursor/rules/interview-review.mdc` | 在目标项目的 Agent 对话中提出面试复盘请求；未自动加载时手动附加该项目 Rule |
| Windsurf / Codeium | `windsurf` | `.windsurf/rules/interview-review.md` | 重新加载项目规则后，在聊天中提出面试复盘请求 |
| Cline | `cline` | `.clinerules/interview-review.md` | 在 Cline 对话中明确要求读取面试记录并复盘 |
| Continue | `continue` | `.continue/rules/interview-review.md` | 重新加载项目规则后，在 Continue Chat 中提出面试复盘请求 |
| GitHub Copilot | `github` | `.github/copilot-instructions.md` | 在目标仓库的 Copilot Chat 中提出面试复盘请求 |
| VSCode 通用副本 | `vscode` | `.vscode/interview-review.md` | 由具体 AI 扩展手动引用；它不是所有 VSCode AI 扩展都会自动加载的统一入口 |

不同版本的 IDE 可能使用不同的刷新或手动附加入口。安装器只负责生成规则文件；如果规则没有自动加载，应先检查目标文件是否存在，再查看当前 IDE 的项目规则设置。GitHub Copilot 用户优先安装 `github`，不要把通用的 `vscode` 副本当成 Copilot 自动入口。

上表路径在默认 `Project` 作用域下相对于目标项目生成。Codex 使用 `-Scope User` 时，同一路径相对于当前用户目录生成，因此成为 `~/.agents/skills/interview-review/SKILL.md`，可供该用户的所有 Codex 项目使用。

### 验证是否生效

先在目标项目中确认对应文件存在。例如 Codex：

```powershell
Test-Path D:\projects\my-interview\.agents\skills\interview-review\SKILL.md
```

然后新开聊天，发送一段最小记录：

```text
$interview-review

面试官：Promise 和 setTimeout 谁先执行？
候选人：Promise 先执行，因为它是微任务。

请进行面试复盘。
```

非 Codex 宿主可以去掉第一行的 `$interview-review`，改成“请使用 interview-review”。生效后，聊天回复应说明报告路径，例如：

```text
复盘已完成，共识别 1 个问题。
报告：D:\projects\my-interview\interview-review-20260905-201530.md
```

打开该报告后，正文开头应类似：

```markdown
## 问题列表

1. Q1 [概念理解] Promise 和 setTimeout 谁先执行？
```

如果没有生成 Markdown 文件，或者报告没有遵循逐题结构，通常说明规则没有加载或当前环境没有文件写入权限。

## 使用

```text
[粘贴面试官与候选人的对话]

请帮我做面试复盘。
```

```text
请读取 ./interview-notes.md 并复盘。
请读取 ./interview-transcript.pdf，只分析系统设计问题。
请读取 ./interview-notes.md，把完整报告写到 ./reports/interview-review.md。
```

调整已经生成的报告：

```text
请把报告中 Q2 的推荐回答压缩成 90 秒口述版。
请在同一报告中补充 Q3 的三轮模拟追问。
请只补充报告中 Q4 的相关知识。
```

## 更新与卸载

更新 Skill 时，在 Skill 仓库中拉取新版本，然后使用原来的目标项目和 IDE 参数重新安装：

```powershell
git pull
pwsh -File .\install.ps1 -Ide codex,cursor,github -Destination D:\projects\my-interview -Force
```

```bash
git pull
bash install.sh -i codex,cursor,github -d /path/to/my-interview -f
```

更新用户级 Codex Skill：

```powershell
git pull
pwsh -File .\install.ps1 -Ide codex -Scope User -Force
```

```bash
git pull
bash install.sh -i codex --scope user -f
```

`-Force` / `-f` 会覆盖对应的生成文件。如果你手动修改过生成副本，应先备份或把改动合并回 canonical。

卸载项目级规则时，删除目标项目中对应的单个生成文件即可，具体路径见“不同 IDE 的安装和触发”表格。卸载用户级 Codex Skill 时，确认没有手动修改后删除 `~/.agents/skills/interview-review` 目录。本仓库不提供自动卸载命令，避免误删用户已经定制过的规则。安装了 `all` 时，也应逐个确认后再删除。

## 常见问题

### 安装后没有触发

确认 IDE 打开的是 `Destination` 指向的目标项目，检查对应规则文件是否存在，然后重新加载窗口或新开聊天。Codex 优先使用 `$interview-review` 做显式验证；其他宿主在请求中明确写“使用 interview-review”。

### 安装器提示文件已存在

默认行为是不覆盖已有文件。确认可以覆盖后，Windows 增加 `-Force`，macOS/Linux 增加 `-f`。

### 安装到了错误的目录

省略 `Destination` / `-d` 时会写入执行命令时的当前目录。重新指定正确的目标项目并安装；确认旧目录中的文件没有用户修改后，再手动删除旧副本。

### 为什么换一个 Codex 项目后找不到 Skill

默认 `Project` 作用域只对安装目标项目生效。需要跨项目使用时，运行 `-Ide codex -Scope User -Force`；安装完成后，在新项目中重新打开 Codex 会话。

### 为什么只分析了前几个问题

旧版本曾按每 5 个问题分批输出。当前版本已经取消分批，默认把所有问题写入一个 Markdown 报告，并在交付前检查问题列表与逐题章节是否一一对应。更新后请重新运行全局安装命令并新开会话；如果仍然只处理前几个问题，检查源文件是否被完整读取，以及报告末尾是否因写入失败而截断。

### PDF 无法读取或内容为空

PDF 解析依赖当前 IDE 或代理环境。文本型 PDF 需要可用的文本提取能力；扫描版 PDF 还需要 OCR。环境不支持时，先把 PDF 转成 `.txt` 或 `.md` 再复盘。

### VSCode 和 GitHub Copilot 应该选哪个

使用 GitHub Copilot Chat 时选择 `github`，生成 `.github/copilot-instructions.md`。`vscode` 只生成通用 Markdown 副本，需要由具体扩展手动引用，不能保证自动加载。

### Cline 应该选哪个

Cline 使用 `-Ide cline`，生成 `.clinerules/interview-review.md`。`-Ide claude` 只用于 Claude Code，不再把两者混用。

## 维护与验证

只编辑 canonical，然后重新生成所有宿主副本：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -Ide all -Force
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\validate-install.ps1
```

macOS / Linux：

```bash
bash install.sh -i all -f
```

仓库结构：

```text
interview-review/
|-- skills/interview-review/SKILL.md          # canonical
|-- install.ps1                               # Windows 安装器
|-- install.sh                                # macOS / Linux 安装器
|-- tests/validate-install.ps1                # 安装回归测试
|-- .agents/skills/interview-review/SKILL.md  # Codex 副本
|-- .claude/skills/interview-review/SKILL.md  # Claude 副本
|-- .trae/skills/interview-review/SKILL.md    # Trae 副本
`-- ...                                       # 其他宿主副本
```

## License

[MIT License](LICENSE)
