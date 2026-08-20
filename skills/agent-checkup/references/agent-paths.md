# agent-paths.md — エージェント別の標準パス台帳

agent-checkup が対象とする 7 つの AI エージェント CLI について、設定・指示ファイル・
ログ・メモリ・保持機構 (自動掃除) の標準的な場所をまとめた一般知識の台帳。

> **注意**: ここに書いたパスは各ツールの標準的な配置であり、**バージョンや
> インストール方法により異なる場合がある**。実在確認は必ず `scripts/detect.sh` と
> `scripts/collect.sh` の実行結果を正とし、この台帳は「どこを見ればよいかの地図」として使う。

> **Windows の場合**: スクリプトは bash 前提のため、**Git Bash または WSL で実行**する。
> WSL では Windows 側 (`/mnt/c/Users/<name>/...`) と Linux 側 (`~`) の両方に設定が
> あり得る点に注意。

## Claude Code

| 種別 | パス | 備考 |
|---|---|---|
| 設定 | `~/.claude/settings.json`, `~/.claude/settings.local.json`, `~/.claude.json` | `~/.claude.json` は認証情報を含む複合ファイル。**中身の認証部分は読まない** |
| グローバル指示 | `~/.claude/CLAUDE.md`, `~/.claude/rules/*.md` | rules/ は無い環境も多い |
| プロジェクト指示 | リポジトリ内の `CLAUDE.md`, `.claude/CLAUDE.md`, `CLAUDE.local.md` | 上位ディレクトリ→cwd の順に読まれる |
| 会話ログ | `~/.claude/projects/<slug>/*.jsonl` | `cleanupPeriodDays` (既定あり) で自動掃除される |
| プロンプト履歴 | `~/.claude/history.jsonl` | 無制限成長。full モードの繰り返し指示検出で読む |
| 編集履歴 | `~/.claude/file-history/` | 自動掃除の対象外のことがあり肥大化しやすい |
| メモリ | `~/.claude/projects/<slug>/memory/` | |
| スキル | `~/.claude/skills/` | |
| フック | `~/.claude/hooks/` | |
| 認証 | `~/.claude/.credentials.json`, `~/.claude.json` | パーミッション (600) 確認のみ |

## Codex CLI (OpenAI)

| 種別 | パス | 備考 |
|---|---|---|
| 設定 | `~/.codex/config.toml` | |
| グローバル指示 | `~/.codex/AGENTS.md` | |
| プロジェクト指示 | リポジトリ内の `AGENTS.md` | |
| セッションログ | `~/.codex/sessions/YYYY/MM/DD/*.jsonl` | バージョンにより約 60 日で自動破棄 |
| ログDB | `~/.codex/logs_2.sqlite` | 無制限成長しやすい |
| 生成画像 | `~/.codex/generated_images/` | 保持機構なし。肥大化の常連 |
| メモリ | `~/.codex/memories/` | |
| 認証 | `~/.codex/auth.json` | パーミッション確認のみ |

## Gemini CLI (Google)

| 種別 | パス | 備考 |
|---|---|---|
| 設定 | `~/.gemini/settings.json` | |
| グローバル指示 | `~/.gemini/GEMINI.md` | 無い環境も多い |
| プロジェクト指示 | リポジトリ内の `GEMINI.md` | |
| 一時ファイル | `~/.gemini/tmp/` | |
| 認証 | `~/.gemini/oauth_creds.json`, `~/.gemini/access_tokens.json` | パーミッション確認のみ |

## Antigravity (Google)

> **最重要の注意**: Antigravity の CLI データは `~/.antigravity` **ではなく**
> `~/.gemini/antigravity-cli/` にある (Gemini CLI と同じ `~/.gemini` に同居する)。
> `~/.antigravity` を探して「未インストール」と誤判定しないこと。

| 種別 | パス | 備考 |
|---|---|---|
| 設定 | `~/.gemini/antigravity-cli/settings.json` | |
| プロジェクト指示 | リポジトリ内の `GEMINI.md` (`AGENTS.md` も読む場合あり) | |
| 会話ログ | `~/.gemini/antigravity-cli/conversations/*.db` | 1 会話 = 1 SQLite。保持機構が無い場合があり肥大化しやすい |
| テキストログ | `~/.gemini/antigravity-cli/log/` | |
| メモリ | `~/.gemini/antigravity-cli/brain/`, `knowledge/`, `implicit/` | |
| 認証 | `~/.gemini/antigravity-cli/antigravity-oauth-token` | パーミッション確認のみ |

## Grok CLI (xAI)

| 種別 | パス | 備考 |
|---|---|---|
| 設定 | `~/.grok/config.toml` | |
| グローバル指示 | `~/.grok/AGENTS.md` (系統により `GROK.md`) | |
| プロジェクト指示 | `AGENTS.md` / `Agents.md` / `CLAUDE.md` / `AGENT.md` など複数の名前を走査する | |
| **字数上限** | **1 ファイル 10,000 字。超過分は警告なしで切り捨てられる** | collect.sh が超過を検出する。重要度・高 |
| セッションログ | `~/.grok/sessions/` | ディレクトリ名は cwd の URL エンコード |
| メモリ | `~/.grok/memtrace/` | |
| スキル | `~/.grok/skills/` (`~/.claude/skills/` も自動探索する場合あり) | |
| 認証 | `~/.grok/auth.json` | パーミッション確認のみ |

## OpenCode

> 設定とデータが XDG 流儀で 2 か所に分かれる点に注意。

| 種別 | パス | 備考 |
|---|---|---|
| 設定 | `~/.config/opencode/opencode.jsonc` (または `.json`) | |
| プロジェクト指示 | リポジトリ内の `AGENTS.md` | |
| データDB | `~/.local/share/opencode/opencode.db` | 無制限成長しやすい |
| ログ | `~/.local/share/opencode/log/` | |
| ストレージ | `~/.local/share/opencode/storage/` | |
| 認証 | `~/.local/share/opencode/auth.json` | パーミッション確認のみ |

## Cursor (CLI / cursor-agent)

| 種別 | パス | 備考 |
|---|---|---|
| 設定 | `~/.cursor/` 配下 | エディタ版と CLI 版でファイル構成が大きく異なる |
| プロジェクト指示 | リポジトリ内の `.cursor/rules/` や `AGENTS.md` | バージョン差が大きい |
| チャット履歴 | `~/.cursor/chats/` (存在すれば) | |
| 認証 | `~/.cursor/auth.json` (存在すれば) | パーミッション確認のみ |

## 指示ファイルの共有・重複に注意

複数エージェントを併用している環境では、`~/AGENTS.md` を Claude Code と Codex と Grok が
それぞれ読む、`CLAUDE.md` と `AGENTS.md` が別内容で乖離している、といった状態が起きやすい。
diagnose フェーズでは「同じ役割のファイルが複数あり内容がずれていないか」を必ず見る。

## 認証情報ファイルの扱い (絶対ルール)

上の各表の「認証」に挙げたファイルは **中身を読まない・開かない・コピーしない**。
確認してよいのはパーミッション (600 = 本人のみ読み書き可、が推奨) だけ。
レポートにもファイル名とパーミッションのみを書き、内容には一切触れない。
