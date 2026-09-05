<#
.SYNOPSIS
  安装 Interview Review Skill 到指定 IDE 的工作目录。

.DESCRIPTION
  读取仓库根目录下的 skills/interview-review/SKILL.md，按目标 IDE 的格式要求，
  写入对应的配置目录。

  支持的 IDE：claude、trae、cursor、windsurf、codex、vscode、cline、continue、github、all。
  -Ide 同时接受 PowerShell 数组和逗号分隔字符串。

.PARAMETER Ide
  目标 IDE 名称。可重复传入以一次性安装到多个 IDE。

.PARAMETER Source
  可选。canonical SKILL.md 的路径，默认仓库根下的 skills/interview-review/SKILL.md。

.PARAMETER Scope
  安装作用域。Project 安装到目标项目；User 安装为当前用户的全局 Skill。
  User 当前只支持 Codex。

.PARAMETER Destination
  可选。目标根目录。Project 默认当前目录，User 默认当前用户目录。
  该参数也可在测试或便携环境中覆盖 User 的用户根目录。

.PARAMETER Force
  覆盖已存在的文件。

.EXAMPLE
  pwsh -File install.ps1 -Ide trae

.EXAMPLE
  pwsh -File install.ps1 -Ide claude,trae,cursor -Force

.EXAMPLE
  pwsh -File install.ps1 -Ide codex -Scope User -Force
#>

[CmdletBinding()]
param(
  [Parameter(Mandatory = $false)]
  [string[]]$Ide = @('claude', 'trae'),

  [Parameter(Mandatory = $false)]
  [string]$Source = $(if ($PSScriptRoot) { Join-Path $PSScriptRoot 'skills/interview-review/SKILL.md' } else { 'skills/interview-review/SKILL.md' }),

  [Parameter(Mandatory = $false)]
  [ValidateSet('Project', 'User')]
  [string]$Scope = 'Project',

  [Parameter(Mandatory = $false)]
  [string]$Destination,

  [Parameter(Mandatory = $false)]
  [switch]$Force
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Source)) {
  throw "找不到 canonical SKILL.md：$Source"
}

$canonical = Get-Content -LiteralPath $Source -Raw -Encoding UTF8

# 不同 IDE 的目标路径与 frontmatter 处理策略：
#   'KEEP'        -> 保留 canonical 自带的 frontmatter（原生 Skill 格式）
#   'STRIP'       -> 完全去掉 frontmatter（Windsurf / VSCode / Cline / Continue / GitHub）
#   非空字符串     -> 用该 frontmatter 替换 canonical 的（Cursor 专属 globs + alwaysApply）
$ideMap = @{
  claude   = @{ Path = '.claude/skills/interview-review/SKILL.md';       Frontmatter = 'KEEP' }
  trae     = @{ Path = '.trae/skills/interview-review/SKILL.md';         Frontmatter = 'KEEP' }
  cursor   = @{ Path = '.cursor/rules/interview-review.mdc';             Frontmatter = "---`ndescription: Review software-engineering interview transcripts question by question, identify concrete answer problems, and provide better answers with follow-up guidance.`nglobs: []`nalwaysApply: false`n---" }
  windsurf = @{ Path = '.windsurf/rules/interview-review.md';            Frontmatter = 'STRIP' }
  codex    = @{ Path = '.agents/skills/interview-review/SKILL.md';        Frontmatter = 'KEEP' }
  vscode   = @{ Path = '.vscode/interview-review.md';                    Frontmatter = 'STRIP' }
  cline    = @{ Path = '.clinerules/interview-review.md';                 Frontmatter = 'STRIP' }
  continue = @{ Path = '.continue/rules/interview-review.md';             Frontmatter = 'STRIP' }
  github   = @{ Path = '.github/copilot-instructions.md';                Frontmatter = 'STRIP' }
}

function Write-IdeFile {
  param(
    [string]$RelPath,
    [string]$Content,
    [string]$Frontmatter,
    [bool]$Force
  )

  $target = Join-Path $Destination $RelPath
  $targetDir = Split-Path -Parent $target
  if (-not (Test-Path -LiteralPath $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
    Write-Host "  创建目录：$targetDir"
  }

  if ((Test-Path -LiteralPath $target) -and -not $Force) {
    Write-Warning "已存在，跳过（使用 -Force 覆盖）：$target"
    return
  }

  # 构造最终内容：根据 Frontmatter 决定 frontmatter 处理策略
  $body = $Content
  $stripped = $null
  if ($body -match '(?s)^---\r?\n.*?\r?\n---\r?\n') {
    $stripped = $body -replace '(?s)^---\r?\n.*?\r?\n---\r?\n', ''
  } else {
    $stripped = $body
  }

  if ($Frontmatter -eq 'STRIP') {
    # 完全去掉 frontmatter
    $final = $stripped
  } elseif ($Frontmatter -eq 'KEEP') {
    # 保留 canonical 自带 frontmatter
    $final = $Content
  } else {
    # 替换为 IDE 专属 frontmatter
    $final = "$Frontmatter`n$stripped"
  }

  # 用 UTF-8（无 BOM）写入，避免 PS 5.1 默认 UTF8 编码写 BOM
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($target, $final, $utf8NoBom)
  Write-Host "  ✓ 已写入：$target"
}

$requested = @(
  $Ide |
    ForEach-Object { $_ -split ',' } |
    ForEach-Object { $_.Trim().ToLowerInvariant() } |
    Where-Object { $_ }
)

if ($requested.Count -eq 0) {
  throw '至少指定一个 IDE。'
}

$unknown = @($requested | Where-Object { $_ -ne 'all' -and -not $ideMap.ContainsKey($_) })
if ($unknown.Count -gt 0) {
  throw "未知 IDE：$($unknown -join ', ')（支持的：$($ideMap.Keys -join ', '), all）"
}

if ($Scope -eq 'User') {
  $unsupported = @($requested | Where-Object { $_ -ne 'codex' })
  if ($unsupported.Count -gt 0) {
    throw "User 作用域当前只支持 codex；不支持：$($unsupported -join ', ')"
  }

  if ([string]::IsNullOrWhiteSpace($Destination)) {
    $Destination = [Environment]::GetFolderPath('UserProfile')
  }
} elseif ([string]::IsNullOrWhiteSpace($Destination)) {
  $Destination = (Get-Location).Path
}

if ([string]::IsNullOrWhiteSpace($Destination)) {
  throw '无法确定安装目标根目录。'
}

$Destination = [IO.Path]::GetFullPath($Destination)
Write-Host "作用域：$Scope"
Write-Host "目标根目录：$Destination"

if ($requested -contains 'all') {
  $targets = @($ideMap.Keys | Sort-Object)
} else {
  $targets = @($requested | Select-Object -Unique)
}

foreach ($key in $targets) {
  $cfg = $ideMap[$key]
  Write-Host "[$key] -> $($cfg.Path)"
  Write-IdeFile -RelPath $cfg.Path -Content $canonical -Frontmatter $cfg.Frontmatter -Force:$Force
}

Write-Host ""
Write-Host "完成。"
