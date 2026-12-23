# 広告モニタリングの進捗

最終更新 2026-12-23

1Password 経由でローカル環境を起動し、Company 名を `iq-product` に設定。
My Claude subscription の接続と管理画面へのアクセスをユーザーが確認。次は広告デモの分析を手動で 1 件実行する。

## 次の作業

1. [x] 1Password の設定、`make up` による起動、管理画面へのログイン。
2. [x] Company 名を `iq-product` に設定し、Claude のサブスク接続を確認。
3. [ ] [Paperclip の手動確認](./README.md#paperclip-での手動確認)に沿って `ads-monitoring` の登録状況と指示を確認する。定期起動はオフにする。
4. [ ] Claude で `make demo` の結果を分析し、CPA 高騰と CV ゼロを区別した日本語の報告を確認する。
5. [ ] Codex の Linux ARM64 対応を調査し、モデルの API キーを渡さずにサブスク認証を検証する。

## 実データ連携前に決めること

- [ ] 既存の集計先の有無、各媒体の対象アカウントと API 利用状況、Yahoo の検索広告・ディスプレイ広告の対象範囲
- [ ] CV の定義と正とするデータソース、集計期間、タイムゾーン、反映遅延の扱い
- [ ] 監視頻度、異常判定の基準、通知先と重複通知の抑制方法。デモの「基準 CPA の 2 倍」は仮設定

## その後の実装と検証

- [ ] Google Ads、Meta Ads、Yahoo 広告の読み取り専用の取得処理を実装し、媒体ごとに管理画面の数値と照合する。
- [ ] 集計結果から Paperclip のタスクを作成し、定期実行・同時実行数 1 件の制御・通知を検証する。
- [ ] EC2 向けに Claude Code と Codex の API キーをそれぞれ Secrets Manager から渡す仕組みを追加し、API 利用予算を決める。
- [ ] [EC2 セットアップ](./README.md#ec2-セットアップ)を実施し、固定 IP からの SSH、Secrets Manager 経由の起動、4 GiB での使用量を確認する。
- [ ] 本番運用前にバックアップと復旧を試す。初回の起動テストではバックアップ未作成の警告あり。

## 将来のコードレビュー（広告監視とは別に管理）

- [x] [個人のハーネスと Organization のコードを分ける方針](./README.md#リポジトリの管理方針)を決定。
- [ ] 着手前に Organization の承認範囲、実行場所、AI への送信条件、GitHub App の対象と権限を確認する。

## 確認済み

- [x] Claude の ACPX 参照先エラーを再現。同梱パッケージを指定し、再起動後の `make check-claude` とヘルスチェックに成功。Codex は固定中のイメージで Linux ARM64 の実行ファイル検証が未対応。

- [x] プロジェクト名を `iq-product-agents` に統一。Compose、Terraform、1Password の参照例、全体構成図に反映。

- [x] [共通の開発指示](AGENTS.md) を整備し、ルートの `CLAUDE.md` は参照のみに統一
- [x] [全体構成図](./docs/overview.html) を作成。現在と計画の切り替え、表示幅、リンク、判定例を確認

- [x] Python テスト 8 件、Compose 設定とシェル構文の検証、Docker での広告デモ
- [x] 一時環境で PostgreSQL と Paperclip を起動し、ヘルスチェックに成功。テスト環境は削除済み
- [x] Terraform の構文検証と SSH 制限のモックテスト 3 件。AWS リソースは未作成

作業を再開するときはこのファイルを確認し、区切りごとに日付・次の作業・確認結果を更新する。
確定したセットアップ手順は [README](./README.md) に残す。秘密値や実際の接続情報はここに記録しない。
