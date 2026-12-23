# iq-product-agents の開発ガイド

Codex と Claude Code に共通する開発指示はこのファイルに集約する。
ルートの `CLAUDE.md` はこのファイルへの参照だけに保つ。

## 作業を始めるとき

1. [進捗表](PROGRESS.md) で現在地と未決事項を確認し、依頼に関係する [README](README.md) の手順を読む。
2. `git status --short` で既存の変更を確認する。依頼に関係のない作業は保持する。
3. 実装・テストと資料に食い違いがあれば、現状と計画を分けて扱う。判断が必要な点は、選択肢と影響を示してユーザーに質問する。回答に依存しない作業は進める。

## 開発範囲

- 当面の対象は Google Ads、Meta Ads、Yahoo 広告の監視。コードレビューは別の実行環境で扱い、広告監視に Organization のリポジトリ権限を渡さない。
- [広告 Agent の指示](agents/ads-monitoring/AGENTS.md) は Paperclip で実行する Agent の役割と出力を定義する。開発手順はルートに置き、実行時の指示と分ける。
- 集計と異常判定は `services/ads/` の Python で再現できるようにする。AI には集計結果を渡し、原因の仮説と確認手順を報告させる。広告設定は自動変更しない。
- サンプルのしきい値を本番の判断基準に流用しない。判定を変える場合は、境界値、CV ゼロ、欠損を含むテストと判定例を照合する。

## 認証とデータ

- ローカルの `.env` は 1Password の参照のみ。常用環境は `make up` で起動する。Claude Code と Codex はサブスク認証を使う方針とし、認証に失敗しても API 課金に自動で切り替えない。
- EC2 では AWS Secrets Manager を使う。モデルは API キー課金とし、個人のログイン情報を転送しない。媒体の認証情報は収集処理だけに渡す。
- 秘密値、実際の広告データ、組織のコードや PR 差分をこのリポジトリに保存しない。テストには架空のデータを使い、認証情報を含むログや展開済みの Compose 設定を出力しない。

## 変更に応じた検証

リポジトリ直下から実行する。実環境へのデプロイや有料 API 呼び出しは通常のテストに含めない。

| 変更対象 | 確認方法 |
|---|---|
| Python、セットアップ、Compose | `make check` で単体テスト、Compose 設定、シェル構文を確認 |
| 広告判定 | `make demo` でサンプル結果を確認。コンテナも変更した場合は `make demo-docker` |
| Paperclip と DB の起動 | 3100 番が空いていることを確認し、`make smoke` で一時環境を検証 |
| Terraform | `infra/terraform/` で初回は `terraform init -backend=false`。続いて `terraform fmt -check -recursive`、`terraform validate`、`terraform test` |
| ドキュメント | 参照先、コマンド、実装状況との整合を確認 |

## 作業を終えるとき

- 作業の区切りで [進捗表](PROGRESS.md) の日付、確認結果、次の作業を更新する。確定した手順は [README](README.md) に、構成の変更は [全体図](docs/overview.html) に反映する。
- 差分と新規ファイルを確認し、実施した検証と未確認の項目を分けて報告する。
