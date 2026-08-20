#!/usr/bin/env bash
# agent-checkup installer
# 検出したランタイム (Claude Code / Codex CLI / OpenCode) にスキルをコピーします。
# 既存のスキルがある場合は .bak-<日時> に退避してから上書きします。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$SCRIPT_DIR/skills/agent-checkup"
STAMP="$(date +%Y%m%d-%H%M%S)"

if [ ! -f "$SRC/SKILL.md" ]; then
  echo "エラー: $SRC/SKILL.md が見つかりません。リポジトリ直下で実行してください。" >&2
  exit 1
fi

installed=()
skipped=()
backups=()

# $1: ランタイム表示名, $2: スキル親ディレクトリ (この下に agent-checkup/ を作る)
install_to() {
  local label="$1" parent="$2"
  local dest="$parent/agent-checkup"
  mkdir -p "$parent"
  if [ -e "$dest" ]; then
    local bak="$dest.bak-$STAMP"
    mv "$dest" "$bak"
    backups+=("$label: 既存のスキルを $bak に退避しました")
  fi
  cp -R "$SRC" "$dest"
  installed+=("$label: $dest")
}

# --- Claude Code ---
if [ -d "$HOME/.claude" ] || command -v claude >/dev/null 2>&1; then
  install_to "Claude Code" "$HOME/.claude/skills"
else
  skipped+=("Claude Code (未検出)")
fi

# --- Codex CLI (Claude 互換スキルを読む) ---
if [ -d "$HOME/.codex" ] || command -v codex >/dev/null 2>&1; then
  install_to "Codex CLI" "$HOME/.codex/skills"
else
  skipped+=("Codex CLI (未検出)")
fi

# --- OpenCode (グローバルは ~/.config/opencode/skills/<name>/SKILL.md) ---
OPENCODE_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
if [ -d "$OPENCODE_CONFIG_DIR" ] || command -v opencode >/dev/null 2>&1; then
  install_to "OpenCode" "$OPENCODE_CONFIG_DIR/skills"
else
  skipped+=("OpenCode (未検出)")
fi

# --- 結果表示 ---
echo ""
echo "=== agent-checkup インストール結果 ==="
if [ ${#installed[@]} -gt 0 ]; then
  echo ""
  echo "インストールした場所:"
  for line in "${installed[@]}"; do echo "  - $line"; done
fi
if [ ${#backups[@]} -gt 0 ]; then
  echo ""
  echo "退避したバックアップ:"
  for line in "${backups[@]}"; do echo "  - $line"; done
fi
if [ ${#skipped[@]} -gt 0 ]; then
  echo ""
  echo "スキップ (インストールされていないランタイム):"
  for line in "${skipped[@]}"; do echo "  - $line"; done
fi

# --- 案内 ---
echo ""
if [ -d "$HOME/.grok" ] || command -v grok >/dev/null 2>&1; then
  echo "Grok CLI: ~/.claude/skills を自動で読むため、追加のコピーは不要です。"
fi
if [ -d "$OPENCODE_CONFIG_DIR" ] || command -v opencode >/dev/null 2>&1; then
  echo "OpenCode: permission で skill が deny になっていると使えません。README の「OpenCode の注意点」を確認してください。"
fi
echo ""
echo "完了しました。"
