#!/usr/bin/env bash
# 安装 Interview Review Skill 到指定 IDE 的工作目录。
#
# 用法：
#   bash install.sh -i trae
#   bash install.sh -i claude,trae,cursor -f
#   bash install.sh -i all
#   ./install.sh -i claude -d /path/to/project
#   bash install.sh -i codex --scope user
#
# 支持的 IDE：claude, trae, cursor, windsurf, codex, vscode, cline, continue, github, all

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_FILE="$SCRIPT_DIR/skills/interview-review/SKILL.md"
DEST_DIR="$(pwd)"
DEST_SET=0
FORCE=0
IDEES="claude,trae"
SCOPE="project"

usage() {
  sed -n '2,13p' "$0"
  exit 0
}

while [ $# -gt 0 ]; do
  case "$1" in
    -i) IDEES="${2:-}"; shift 2 ;;
    -s) SRC_FILE="${2:-}"; shift 2 ;;
    -d) DEST_DIR="${2:-}"; DEST_SET=1; shift 2 ;;
    --scope) SCOPE="${2:-}"; shift 2 ;;
    -f) FORCE=1; shift ;;
    -h) usage ;;
    --) shift; break ;;
    -*) echo "未知参数：$1" >&2; exit 2 ;;
    *)  break ;;
  esac
done

if [[ ! -f "$SRC_FILE" ]]; then
  echo "找不到 canonical SKILL.md：$SRC_FILE" >&2
  exit 1
fi

IFS=',' read -ra RAW_LIST <<< "$IDEES"
LIST=()
for raw in "${RAW_LIST[@]}"; do
  name="$(echo "$raw" | tr 'A-Z' 'a-z' | xargs)"
  if [[ -n "$name" ]]; then
    LIST+=("$name")
  fi
done

if [[ ${#LIST[@]} -eq 0 ]]; then
  echo "至少指定一个 IDE。" >&2
  exit 2
fi

case "$(echo "$SCOPE" | tr 'A-Z' 'a-z')" in
  project)
    SCOPE="project"
    ;;
  user)
    SCOPE="user"
    if [[ ${#LIST[@]} -ne 1 || "${LIST[0]}" != "codex" ]]; then
      echo "user 作用域当前只支持 codex。" >&2
      exit 2
    fi
    if [[ $DEST_SET -eq 0 ]]; then
      DEST_DIR="$(cd ~ && pwd)"
    fi
    ;;
  *)
    echo "未知作用域：$SCOPE（支持 project、user）" >&2
    exit 2
    ;;
esac

echo "作用域：$SCOPE"
echo "目标根目录：$DEST_DIR"

# 每个 IDE 的：目标路径 | frontmatter 策略（KEEP=保留；STRIP=移除；其他值=替换）。
# 使用 case 而不是 Bash 4 关联数组，以兼容 macOS 自带的 Bash 3.2。
get_entry() {
  case "$1" in
    claude)   printf '%s' '.claude/skills/interview-review/SKILL.md|KEEP' ;;
    trae)     printf '%s' '.trae/skills/interview-review/SKILL.md|KEEP' ;;
    cursor)   printf '%s' '.cursor/rules/interview-review.mdc|---\ndescription: Review software-engineering interview transcripts question by question, identify concrete answer problems, and provide better answers with follow-up guidance.\nglobs: []\nalwaysApply: false\n---' ;;
    windsurf) printf '%s' '.windsurf/rules/interview-review.md|STRIP' ;;
    codex)    printf '%s' '.agents/skills/interview-review/SKILL.md|KEEP' ;;
    vscode)   printf '%s' '.vscode/interview-review.md|STRIP' ;;
    cline)    printf '%s' '.clinerules/interview-review.md|STRIP' ;;
    continue) printf '%s' '.continue/rules/interview-review.md|STRIP' ;;
    github)   printf '%s' '.github/copilot-instructions.md|STRIP' ;;
    *) return 1 ;;
  esac
}

strip_frontmatter() {
  awk '
    NR == 1 && $0 == "---" { in_frontmatter = 1; next }
    in_frontmatter && $0 == "---" { in_frontmatter = 0; removed = 1; next }
    !in_frontmatter { print }
  ' "$1"
}

write_one() {
  local name="$1"
  local entry
  if ! entry="$(get_entry "$name")"; then
    echo "  ⚠ 未知 IDE：$name"
    return 2
  fi

  local rel="${entry%%|*}"
  local fm="${entry#*|}"
  local target="$DEST_DIR/$rel"
  local dir
  dir="$(dirname "$target")"

  mkdir -p "$dir"
  echo "  → $target"

  if [[ -e "$target" && $FORCE -eq 0 ]]; then
    echo "    ⚠ 已存在，跳过（-f 覆盖）"
    return
  fi

  # 决定 frontmatter 处理策略：
  #   - $fm == STRIP  -> 完全去掉 frontmatter（windsurf/vscode/cline/continue/github 不需要）
  #   - $fm != 空     -> 用 $fm 替换 frontmatter（cursor 专属 frontmatter）
  #   - $fm == KEEP   -> 保留 canonical 自带 frontmatter
  if [[ "$fm" == "STRIP" ]]; then
    strip_frontmatter "$SRC_FILE" > "$target"
  elif [[ "$fm" == "KEEP" ]]; then
    cp "$SRC_FILE" "$target"
  else
    printf '%b\n' "$fm" > "$target"
    strip_frontmatter "$SRC_FILE" >> "$target"
  fi
}

# 处理已标准化的 IDE 列表
for name in "${LIST[@]}"; do
  if [[ "$name" == "all" ]]; then
    for k in claude trae codex cursor windsurf vscode cline continue github; do
      echo "[$k]"
      write_one "$k"
    done
  else
    echo "[$name]"
    write_one "$name"
  fi
done

echo ""
echo "完成。"
