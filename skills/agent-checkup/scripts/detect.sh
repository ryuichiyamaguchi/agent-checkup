#!/usr/bin/env bash
# detect.sh — インストール済み AI エージェントの検出 (read-only)
#
# ホームディレクトリの設定ディレクトリの存在と、コマンド (バイナリ) の有無を調べ、
# 検出されたエージェントだけを 1 行 1 エージェントで出力する。
#
# 出力形式 (タブ区切り):
#   <id> <表示名> <設定ディレクトリ> <バイナリのパス or ->
#
# 使い方:
#   bash detect.sh          # 検出されたエージェントのみ
#   bash detect.sh --all    # 未検出のエージェントも "(not found)" として表示
#
# 何も変更しない。ネットワーク通信もしない。
set -u

SHOW_ALL=no
[ "${1:-}" = "--all" ] && SHOW_ALL=yes

H="${HOME}"

# 候補バイナリのうち最初に見つかったパスを返す。無ければ "-"
find_bin() {
  local b p
  for b in "$@"; do
    p=$(command -v "$b" 2>/dev/null) && [ -n "$p" ] && { printf '%s\n' "$p"; return 0; }
  done
  printf -- '-\n'
  return 1
}

# check <id> <表示名> <設定ディレクトリ> <バイナリ候補...>
# ディレクトリかバイナリのどちらかがあれば「検出」とする
check() {
  local id="$1" name="$2" dir="$3"
  shift 3
  local bin dir_ok=no
  [ -d "$dir" ] && dir_ok=yes
  bin=$(find_bin "$@") || true
  if [ "$dir_ok" = yes ] || [ "$bin" != "-" ]; then
    printf '%s\t%s\t%s\t%s\n' "$id" "$name" "$dir" "$bin"
  elif [ "$SHOW_ALL" = yes ]; then
    printf '%s\t%s\t(not found)\t-\n' "$id" "$name"
  fi
}

# 対象 7 エージェント。パスの詳細と注意点は references/agent-paths.md を参照。
# 注意: Antigravity は ~/.antigravity ではなく ~/.gemini/antigravity-cli に住む。
check claude-code "Claude Code"  "$H/.claude"                 claude
check codex       "Codex CLI"    "$H/.codex"                  codex
check gemini-cli  "Gemini CLI"   "$H/.gemini"                 gemini
check antigravity "Antigravity"  "$H/.gemini/antigravity-cli" agy antigravity
check grok        "Grok CLI"     "$H/.grok"                   grok
check opencode    "OpenCode"     "$H/.config/opencode"        opencode
check cursor      "Cursor"       "$H/.cursor"                 cursor-agent cursor

exit 0
