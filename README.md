# agent-checkup

PC の中の AI エージェント CLI をまとめて健康診断する Claude Code スキルです。

Claude Code、Codex CLI、Gemini CLI と使うツールが増えるほど、ホームディレクトリには
会話ログ・生成画像・設定バックアップ・指示ファイル (`CLAUDE.md` / `AGENTS.md`) が
静かに溜まっていきます。数 GB のログが残っていたり、認証情報ファイルが誰でも読める
権限になっていたり、指示ファイルが長くなりすぎてエージェントが言うことを聞かなく
なっていたり——そういう「エージェント環境の不調」を見つけて、**承認を得たものだけ**
片付けます。

## なにをするか

Claude Code に「エージェントの健康診断して」と頼むと、次の順で動きます。

1. **検出** — インストール済みのエージェントを自動で見つける (無いものは対象外)
2. **収集** — ディスク使用量、30/60/90 日より古いログ、認証ファイルの権限などを
   読み取り専用で集める
3. **診断** — 肥大化した指示ファイル、実在しないパスへの言及、古いログの溜まりすぎ、
   権限の緩い認証ファイルなどを見つける
4. **レポート** — `~/agent-checkup-reports/日付.md` に保存。専門用語には説明を添え、
   削除提案には必ず容量と理由が付きます
5. **承認** — 何をするかを選択肢で提示。**あなたが選んだものだけ**実行します
6. **適用** — 実行前に対象を `~/.agent-checkup/backups/` へ退避してから片付け、
   結果を実測して報告します

## 対応エージェント

| エージェント | 見る場所 |
|---|---|
| Claude Code | `~/.claude` |
| Codex CLI | `~/.codex` |
| Gemini CLI | `~/.gemini` |
| Antigravity | `~/.gemini/antigravity-cli` |
| Grok CLI | `~/.grok` |
| OpenCode | `~/.config/opencode` + `~/.local/share/opencode` |
| Cursor | `~/.cursor` |

インストールされていないものは自動でスキップされます。

## インストール

このリポジトリの `skills/agent-checkup` を Claude Code のスキル置き場にコピーする
だけです。

```bash
git clone https://github.com/ryuichiyamaguchi/agent-checkup.git
mkdir -p ~/.claude/skills
cp -r agent-checkup/skills/agent-checkup ~/.claude/skills/
```

アンインストールは `rm -rf ~/.claude/skills/agent-checkup` です。

## 使い方

Claude Code の会話でこう頼みます。

```
エージェントの健康診断して
```

```
AIエージェントの設定を掃除して。fullモードで
```

| モード | 内容 |
|---|---|
| quick (既定) | 衛生チェック。ディスク・古いログ・権限・指示ファイルの行数 |
| full | quick に加えて指示ファイルの中身の品質監査と、会話ログから「何度も同じ注意をしていないか」の検出 |

スクリプト部分だけを手で動かして様子を見ることもできます (何も変更しません)。

```bash
bash ~/.claude/skills/agent-checkup/scripts/detect.sh    # 何が検出されるか
bash ~/.claude/skills/agent-checkup/scripts/collect.sh   # 診断の元データ
```

Windows の場合は Git Bash または WSL で実行してください。

## ai-env-map との関係

同作者の [ai-env-map](https://github.com/ryuichiyamaguchi/ai-env-map) は、散らばった
設定を階層構造のまま 1 枚の HTML に**可視化**するツールです。agent-checkup は
**診断と掃除**を担当します。役割が違うので競合せず、「まず ai-env-map で全体像を見て、
agent-checkup で片付ける」という使い方が相性のよい組み合わせです。

## 安全性

- **ネットワーク通信は一切しません**。すべてローカルのファイル読み書きだけです
- **削除・書き換えは必ず事前に確認します**。承認していないものは何も変わりません
- 変更の前に対象ファイルを `~/.agent-checkup/backups/日付/` へ退避します
- 認証情報ファイル (auth.json、oauth_creds など) は**中身を読みません**。
  確認するのは権限設定 (本人以外が読めないか) だけです
- 収集スクリプト (`detect.sh` / `collect.sh`) は読み取り専用で、単体で実行しても
  何も変更しません

## ライセンス

MIT
