#!/usr/bin/env bash
# collect.sh — 検出済みエージェントの衛生情報を収集する (read-only)
#
# detect.sh の結果に基づき、存在するエージェントについてだけ以下を出力する:
#   - ディスク使用量の内訳
#   - ログ/履歴の世代分布 (30・60・90 日より古いものの件数と容量)
#   - 設定バックアップの散乱 (*.bak* 等)
#   - 一時ファイルの残骸 (7 日超)
#   - 認証情報ファイルのパーミッション (中身は一切読まない)
#   - 指示ファイル (CLAUDE.md / AGENTS.md / GEMINI.md 等) の行数・文字数
#   - Grok の 10,000 字上限チェック (超過分は無言で切り捨てられるため)
#
# 何も変更しない。ネットワーク通信もしない。
# macOS / Linux 両対応 (stat の -f / -c 差異を吸収)。Windows は Git Bash か WSL で実行。
set -u

H="${HOME}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# ---- OS 差異の吸収 (BSD stat / GNU stat) ----------------------------------
if stat -f '%Sp' "$H" >/dev/null 2>&1; then
  perm_of()  { stat -f '%Sp' "$1" 2>/dev/null; }
  mtime_of() { stat -f '%Sm' -t '%Y-%m-%d' "$1" 2>/dev/null; }
else
  perm_of()  { stat -c '%A' "$1" 2>/dev/null; }
  mtime_of() { stat -c '%y' "$1" 2>/dev/null | cut -d' ' -f1; }
fi

section() { echo ""; echo "## $1"; }

# gen_dist <dir> [glob] — 世代分布: 総数 / 30・60・90 日超の件数 / 30 日超の容量
gen_dist() {
  local d="$1" g="${2:-*}"
  [ -e "$d" ] || return 0
  local total c30 c60 c90 sz30
  total=$(find "$d" -name "$g" -type f 2>/dev/null | wc -l | tr -d ' ')
  c30=$(find "$d" -name "$g" -type f -mtime +30 2>/dev/null | wc -l | tr -d ' ')
  c60=$(find "$d" -name "$g" -type f -mtime +60 2>/dev/null | wc -l | tr -d ' ')
  c90=$(find "$d" -name "$g" -type f -mtime +90 2>/dev/null | wc -l | tr -d ' ')
  sz30=$(find "$d" -name "$g" -type f -mtime +30 -exec du -ck {} + 2>/dev/null | tail -1 | awk '{print int($1/1024)"MB"}')
  echo "  $d : total=$total  >30d=$c30(${sz30:-0MB})  >60d=$c60  >90d=$c90  size=$(du -sh "$d" 2>/dev/null | awk '{print $1}')"
}

file_size() { [ -f "$1" ] && du -sh "$1" 2>/dev/null | awk '{print "  "$1" "$2}'; }

# 認証ファイル: パーミッションのみ確認。600 (-rw-------) 以外は警告を付ける
auth_perm() {
  local f="$1" p
  [ -f "$f" ] || return 0
  p=$(perm_of "$f")
  case "$p" in
    -rw-------) echo "  ok   $p $f" ;;
    *)          echo "  WARN $p $f  (600 推奨: chmod 600 で本人以外読めなくする)" ;;
  esac
}

# 指示ファイル: 行数・文字数・最終更新日
instr_file() {
  local f="$1"
  [ -f "$f" ] || return 0
  echo "  $(wc -l < "$f" | tr -d ' ') lines / $(wc -m < "$f" | tr -d ' ') chars / updated $(mtime_of "$f") : $f"
}

# ---- 検出 -----------------------------------------------------------------
DETECTED="$(bash "$SCRIPT_DIR/detect.sh")"

has() { printf '%s\n' "$DETECTED" | cut -f1 | grep -qx "$1"; }

echo "# agent-checkup collect $(date '+%Y-%m-%d %H:%M')"

section "detected-agents (検出されたエージェント)"
if [ -n "$DETECTED" ]; then
  printf '%s\n' "$DETECTED" | sed 's/^/  /'
else
  echo "  (none detected)"
  echo ""
  echo "# collect done"
  exit 0
fi

# ---- ディスク内訳 ----------------------------------------------------------
section "disk-usage (エージェント別ディスク使用量)"
printf '%s\n' "$DETECTED" | while IFS="$(printf '\t')" read -r id name dir bin; do
  [ -d "$dir" ] && du -sh "$dir" 2>/dev/null | awk '{print "  "$0}'
done
has opencode && [ -d "$H/.local/share/opencode" ] && \
  du -sh "$H/.local/share/opencode" 2>/dev/null | awk '{print "  "$0"  (OpenCode データ側)"}'

# ---- 世代分布 --------------------------------------------------------------
section "generation-distribution (世代分布: 30/60/90 日より古いログ等)"
if has claude-code; then
  gen_dist "$H/.claude/projects" "*.jsonl"
  gen_dist "$H/.claude/file-history"
  gen_dist "$H/.claude/shell-snapshots"
  gen_dist "$H/.claude/todos"
fi
if has codex; then
  gen_dist "$H/.codex/sessions" "*.jsonl"
  gen_dist "$H/.codex/generated_images"
  gen_dist "$H/.codex/archived_sessions"
fi
if has gemini-cli; then
  gen_dist "$H/.gemini/tmp"
fi
if has antigravity; then
  gen_dist "$H/.gemini/antigravity-cli/conversations"
  gen_dist "$H/.gemini/antigravity-cli/log"
fi
if has grok; then
  gen_dist "$H/.grok/sessions"
fi
if has opencode; then
  gen_dist "$H/.local/share/opencode/log"
  gen_dist "$H/.local/share/opencode/storage"
fi
if has cursor; then
  gen_dist "$H/.cursor/chats"
fi

# ---- 無制限成長の監視対象 --------------------------------------------------
section "unbounded-files (自動掃除されず育ち続けるファイル)"
has claude-code && file_size "$H/.claude/history.jsonl"
if has codex; then
  file_size "$H/.codex/logs_2.sqlite"
  file_size "$H/.codex/state_5.sqlite"
fi
has opencode && file_size "$H/.local/share/opencode/opencode.db"

section "giant-files (単体 100MB 超のログ・セッション)"
GIANT_DIRS=""
has claude-code && GIANT_DIRS="$GIANT_DIRS $H/.claude/projects"
has codex       && GIANT_DIRS="$GIANT_DIRS $H/.codex/sessions"
has grok        && GIANT_DIRS="$GIANT_DIRS $H/.grok/sessions"
if [ -n "$GIANT_DIRS" ]; then
  # shellcheck disable=SC2086
  find $GIANT_DIRS -type f -size +100M -exec du -m {} + 2>/dev/null | sort -rn | awk '{print "  "$1"MB "$2}'
fi

# ---- バックアップ散乱 ------------------------------------------------------
section "backup-scatter (設定ディレクトリに同居する手動バックアップ)"
printf '%s\n' "$DETECTED" | while IFS="$(printf '\t')" read -r id name dir bin; do
  [ -d "$dir" ] || continue
  find "$dir" -maxdepth 1 -type f \( -name '*.bak*' -o -name '*.backup*' -o -name '*.old' \) 2>/dev/null | \
    while read -r f; do echo "  $(du -sh "$f" 2>/dev/null)"; done
done

# ---- 一時ファイル残骸 ------------------------------------------------------
section "tmp-leftovers (7 日より古い一時ファイル)"
printf '%s\n' "$DETECTED" | while IFS="$(printf '\t')" read -r id name dir bin; do
  [ -d "$dir" ] || continue
  find "$dir" -maxdepth 1 -type f \( -name '*.tmp' -o -name '*.tmp.*' -o -name '*.swp' \) -mtime +7 2>/dev/null | \
    while read -r f; do echo "  $(du -sh "$f" 2>/dev/null)"; done
done

# ---- 認証ファイルのパーミッション ------------------------------------------
section "auth-permissions (認証ファイルの権限。中身は読まない)"
if has claude-code; then
  auth_perm "$H/.claude/.credentials.json"
  auth_perm "$H/.claude.json"
fi
has codex && auth_perm "$H/.codex/auth.json"
if has gemini-cli; then
  auth_perm "$H/.gemini/oauth_creds.json"
  auth_perm "$H/.gemini/access_tokens.json"
fi
has antigravity && auth_perm "$H/.gemini/antigravity-cli/antigravity-oauth-token"
has grok && auth_perm "$H/.grok/auth.json"
has opencode && auth_perm "$H/.local/share/opencode/auth.json"
has cursor && auth_perm "$H/.cursor/auth.json"

# ---- 指示ファイル ----------------------------------------------------------
section "instruction-files (指示ファイルの行数・文字数・最終更新)"
# グローバル (ホーム直下・設定ディレクトリ直下) の指示ファイルのみ。
# プロジェクト内の指示ファイルはスキル本体がユーザーと相談して対象を決める。
instr_file "$H/CLAUDE.md"
instr_file "$H/AGENTS.md"
instr_file "$H/GEMINI.md"
if has claude-code; then
  instr_file "$H/.claude/CLAUDE.md"
  for f in "$H/.claude/rules/"*.md; do instr_file "$f"; done
fi
if has codex; then
  instr_file "$H/.codex/AGENTS.md"
fi
if has gemini-cli; then
  instr_file "$H/.gemini/GEMINI.md"
fi
if has grok; then
  instr_file "$H/.grok/AGENTS.md"
  instr_file "$H/.grok/GROK.md"
fi
if has opencode; then
  instr_file "$H/.config/opencode/AGENTS.md"
fi

# ---- Grok 10,000 字上限 ----------------------------------------------------
if has grok; then
  section "grok-10k-limit (Grok は 1 ファイル 10,000 字を超えると超過分を無言で捨てる)"
  GROK_OVER=0
  for f in "$H/CLAUDE.md" "$H/AGENTS.md" "$H/.claude/CLAUDE.md" "$H/.codex/AGENTS.md" \
           "$H/.grok/AGENTS.md" "$H/.grok/GROK.md"; do
    if [ -f "$f" ]; then
      chars=$(wc -m < "$f" | tr -d ' ')
      if [ "$chars" -gt 10000 ]; then
        echo "  OVER: $f ($chars chars) — Grok が読むパスにある場合、10,000 字以降は無視される"
        GROK_OVER=1
      fi
    fi
  done
  [ "$GROK_OVER" = 0 ] && echo "  (10,000 字を超える指示ファイルなし)"
fi

echo ""
echo "# collect done"
