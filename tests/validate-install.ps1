[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

function Assert-True {
  param(
    [bool]$Condition,
    [string]$Message
  )

  if (-not $Condition) {
    throw "Assertion failed: $Message"
  }
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$installer = Join-Path $repoRoot 'install.ps1'
$canonicalPath = Join-Path $repoRoot 'skills/interview-review/SKILL.md'
$tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$testRoot = [IO.Path]::GetFullPath((Join-Path $tempBase ("interview-review-test-" + [guid]::NewGuid().ToString('N'))))

if (-not $testRoot.StartsWith($tempBase, [StringComparison]::OrdinalIgnoreCase)) {
  throw "Refusing test path outside the temporary directory: $testRoot"
}

try {
  New-Item -ItemType Directory -Path $testRoot | Out-Null

  & $installer -Ide 'claude,cursor,codex,github,vscode' -Destination $testRoot -Force

  $canonical = [IO.File]::ReadAllText($canonicalPath)
  $stripped = [regex]::Replace($canonical, '(?s)^---\r?\n.*?\r?\n---\r?\n', '')

  $claudePath = Join-Path $testRoot '.claude/skills/interview-review/SKILL.md'
  $codexPath = Join-Path $testRoot '.agents/skills/interview-review/SKILL.md'
  $cursorPath = Join-Path $testRoot '.cursor/rules/interview-review.mdc'
  $githubPath = Join-Path $testRoot '.github/copilot-instructions.md'
  $vscodePath = Join-Path $testRoot '.vscode/interview-review.md'

  foreach ($path in @($claudePath, $codexPath, $cursorPath, $githubPath, $vscodePath)) {
    Assert-True (Test-Path -LiteralPath $path) "Missing generated file: $path"
  }

  Assert-True ([IO.File]::ReadAllText($claudePath) -ceq $canonical) 'Claude copy did not preserve canonical frontmatter'
  Assert-True ([IO.File]::ReadAllText($codexPath) -ceq $canonical) 'Codex copy did not preserve canonical frontmatter'
  Assert-True ([IO.File]::ReadAllText($githubPath) -ceq $stripped) 'GitHub Copilot copy did not strip frontmatter correctly'
  Assert-True ([IO.File]::ReadAllText($vscodePath) -ceq $stripped) 'VSCode copy did not strip frontmatter correctly'

  $cursor = [IO.File]::ReadAllText($cursorPath)
  Assert-True ($cursor -match '(?m)^alwaysApply: false$') 'Cursor rule should be applied on demand'
  Assert-True ($cursor -notmatch '(?m)^alwaysApply: true$') 'Cursor rule should not be globally applied'
  Assert-True ($cursor -match '(?m)^# Interview Review$') 'Cursor rule is missing the canonical body'

  & $installer -Ide all -Destination $testRoot -Force
  foreach ($relativePath in @(
    '.trae/skills/interview-review/SKILL.md',
    '.windsurf/rules/interview-review.md',
    '.clinerules/interview-review.md',
    '.continue/rules/interview-review.md'
  )) {
    $path = Join-Path $testRoot $relativePath
    Assert-True (Test-Path -LiteralPath $path) "The all target did not generate: $relativePath"
  }

  $userRoot = Join-Path $testRoot 'user-root'
  & $installer -Ide codex -Scope User -Destination $userRoot -Force
  $userCodexPath = Join-Path $userRoot '.agents/skills/interview-review/SKILL.md'
  Assert-True (Test-Path -LiteralPath $userCodexPath) 'User scope did not generate the global Codex skill'
  Assert-True ([IO.File]::ReadAllText($userCodexPath) -ceq $canonical) 'User-scoped Codex skill does not match canonical'

  $unsupportedUserScopeFailed = $false
  try {
    & $installer -Ide cursor -Scope User -Destination $userRoot -Force
  } catch {
    $unsupportedUserScopeFailed = $true
  }
  Assert-True $unsupportedUserScopeFailed 'User scope should reject unsupported IDEs'

  $unknownFailed = $false
  try {
    & $installer -Ide 'not-an-ide' -Destination $testRoot -Force
  } catch {
    $unknownFailed = $true
  }
  Assert-True $unknownFailed 'An unknown IDE should fail instead of being skipped'

  Write-Host 'Install regression tests passed.'
} finally {
  if (Test-Path -LiteralPath $testRoot) {
    $resolved = [IO.Path]::GetFullPath($testRoot)
    if (-not $resolved.StartsWith($tempBase, [StringComparison]::OrdinalIgnoreCase)) {
      throw "Refusing to clean a path outside the temporary directory: $resolved"
    }
    Remove-Item -LiteralPath $resolved -Recurse -Force
  }
}
