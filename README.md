# iq-product-agents

[全体構成図（HTML）](./docs/overview.html) · [現在の進捗・次の作業・未決事項](./PROGRESS.md)

Paperclip で広告監視を始めるための雛形。最初の対象は Google Ads、Meta Ads、Yahoo 広告。
広告監視の実行環境にはレビュー対象リポジトリのアクセス権を渡さない。

## リポジトリの管理方針

個人の非公開リポジトリ `iq-product-agents` には汎用の Agent 定義、共通規約、セットアップ手順を置く。
Organization 固有の規約やソースコードは Organization 側で管理する。秘密鍵、実データ、PR 差分や実行ログは個人リポジトリに保存しない。

### 将来のコードレビュー

レビュー機能は未実装。導入前に、コードの取得先、実行環境、AI サービスへの送信範囲と利用可能な契約を Organization に確認する。

- Organization 所有の非公開 GitHub App を対象リポジトリだけにインストールする。初期権限は読み取りに限定し、レビュー投稿を有効にする段階で必要な書き込み権限を追加する。
- Organization が承認した環境で、`iq-product-agents` の外に PR ごとの作業領域を用意する。個人管理のコードを実行する際は、Organization 側で確認したバージョンを使う。
- PR のコードを実行するコンテナには広告の認証情報、GitHub App の秘密鍵、レビュー投稿用のトークンを渡さない。

## ローカルで試す

Python 3.10 以上、Make、Docker Compose v2 以降を使用する。
リポジトリ直下で実行する。

```sh
make demo          # Python だけで集計済みサンプルを判定
make check         # Compose 検証、テスト、シェル構文確認
make demo-docker   # 外部通信なしで同じサンプルを判定
make smoke         # 3100 番が空いていれば一時 DB と Paperclip をテストし、終了時に破棄
```

### ローカル常用環境と 1Password

[1Password CLI の op run](https://developer.1password.com/docs/cli/reference/commands/run/) で起動時だけ参照を解決する。
1Password CLI v2 をセットアップし、デスクトップアプリとの連携またはサインインを済ませる。
以下の Vault とアイテム名は仮の値。既存の名前に合わせて .env の参照を編集できる。

1. `make setup` で .env.example から参照だけの .env を用意する。既存ファイルは上書きしない。
2. Vault `iq-product-agents` のアイテム `paperclip-local` に次の 3 フィールドを作る。
   それぞれ異なるランダムな英数字 64 文字を生成し、非表示フィールドとして保存する。
   DB 接続 URL に埋め込むため記号は使わない。
   - `POSTGRES_PASSWORD`
   - `BETTER_AUTH_SECRET`
   - `PAPERCLIP_TOOL_ACTION_SIGNING_SECRET`
3. `.env` に平文の秘密値は書かない。LOCAL_ 付きの環境変数を起動スクリプトで検証してから Compose に渡す。

```sh
make up            # op run で DB と Paperclip を起動
make status
curl -fsS http://localhost:3100/api/health
```

[管理画面](http://localhost:3100) で初回管理者を登録する。
初期登録用リンクが必要ならローカルで `docker compose logs paperclip` を確認し、ログの共有は避ける。
停止は `make down`。DB と Paperclip の名前付きボリュームは残る。
`make setup` は既存の .env を保持する。手動コピーは不要。ローカルでの復旧には元の 1Password の値と両ボリュームのバックアップが必要。

## 分離の範囲

| サービス | 実行 | アクセス |
|---|---|---|
| paperclip | 常駐 | 127.0.0.1:3100、管理用 DB、読み取り専用の Agent 指示 |
| db | 常駐 | 内部ネットワークのみ。広告の保存には未使用 |
| ads | デモ時のみ | 非 root、読み取り専用、ネットワークなし、DB・API キーなし |

デモの CPA は円建ての費用 ÷ CV。比較対象は同条件の基準 CPA と仮定する。
仮のしきい値は基準の 2 倍以上。CV がゼロなら費用が基準 CPA の 2 倍以上で調査対象、それ未満は保留。
サンプルでは Google が high_cpa、Meta が ok、Yahoo が zero_cv になる。

## Claude Code と Codex の認証方針

| 環境 | Claude Code | Codex |
|---|---|---|
| ローカル | Claude のサブスクリプション | ChatGPT のサブスクリプション |
| EC2 | Anthropic API キー | OpenAI API キー |

ローカルの 1Password 参照は DB と Paperclip の秘密値用。モデルの API キーは設定しない。
現状の Compose はホストの CLI ログイン情報を共有していない。Paperclip の My Claude subscription は接続確認済み。Claude によるタスク実行と Codex の接続は未検証。
EC2 ではモデルごとに AWS Secrets Manager で API キーを管理し、使用する実行環境だけに渡す予定。個人のログイン情報は転送しない。

### Claude の接続テストでパッケージの参照先エラーが出た場合

`resolves outside the selected provider root` は、ACPX がパッケージの実体を許可範囲内で見つけられなかったことを示す。
固定中の Docker イメージでは、Compose の `PAPERCLIP_ACPX_PROVIDER_PACKAGE_ROOT` に同梱の
`/opt/paperclip-runner/provider-pack` を指定する。検証は無効化しない。

1. `make up` で設定を反映し、`make check-claude` を実行する。これは起動中のコンテナでパッケージだけを検証する。
2. `Claude ACPX installation OK` が出たら管理画面で My Claude subscription を再テストする。認証とモデル実行は別途確認する。

固定中のイメージでは Linux ARM64 の Codex ACPX 検証が未対応。Claude の検証結果から Codex の利用可否は判断できない。

## Paperclip での手動確認

1. 管理画面で会社 `iq-product` を開き、`ads-monitoring` が未登録なら作成する。定期起動はオフにする。
2. [指示ファイル](agents/ads-monitoring/AGENTS.md) を Agent の指示として登録する。コンテナ内の参照先は
   `/opt/iq/ads-monitoring/AGENTS.md`。マウントだけでは Agent は登録されない。
3. 初回は手動タスクに `make demo` の出力を貼り付けて分析対象にする。
   実行前にアダプターを設定し、上記の環境に対応する認証方式を確認する。

この雛形では **広告の判定処理** を分離している。Paperclip のローカルアダプターで起動する CLI は
Paperclip と同じコンテナで動くため、Agent ごとの隔離にはならない。
実データ導入時には、媒体トークンを専用の収集ジョブだけに渡し、分析用の実行環境には集計結果だけを渡す。
同時実行は 1 件を想定。強制的なキュー制御、媒体 API、タスク自動登録、定期実行、通知は未実装。

## 本番の設定と変更履歴

ローカルは検証専用とし、Paperclip の設定、DB、作業ファイルを本番と同期しない。本番の Company と Agent は本番環境で設定する。

| 対象 | 変更する場所 | 履歴・保存先 |
|---|---|---|
| Terraform、Compose、収集・判定コード、Agent 指示、共通 Skills | リポジトリで変更してデプロイ | Git のコミット履歴 |
| Company、Agent の役割、モデル、Heartbeat、予算 | 本番の Paperclip 管理画面 | PostgreSQL（`pgdata`）。Agent 設定の変更履歴は `agent_config_revisions` を参照 |
| タスク・実行記録 | 本番の Paperclip 管理画面で確認 | PostgreSQL。関連する作業ファイルは `paperclip-data` も保全 |
| 本番の認証情報 | AWS Secrets Manager | シークレットのバージョン。Git には秘密値を含めない |

### Agent 指示の反映と復旧

- 本番では [広告 Agent の指示](agents/ads-monitoring/AGENTS.md) を Git で管理し、Paperclip から `external` で読み取り専用の `/opt/iq/ads-monitoring/AGENTS.md` を参照する方針。初回設定時は実際に参照される内容を確認する。マウントだけでは切り替わらない。
- 現在のローカルは `managed`。指示本文は `paperclip-data` 内、変更履歴は PostgreSQL の `agent_instruction_revisions` に保存される。管理画面での編集は Git に反映されない。
- Git 管理の変更は対象コミットを戻して再デプロイする。管理画面の変更は Git で戻せないため、重要な設定は変更前後の値と理由を秘密情報を除いて記録する。
- 本番開始前に PostgreSQL と `paperclip-data` の整合が取れるバックアップを用意し、対応する Git の版とシークレットで復旧を試す。バックアップの自動化は未実装。

## EC2 セットアップ

東京リージョンの既存パブリックサブネットを使用する。インターネットゲートウェイへの経路と DNS が必要。
Ubuntu 24.04、t3.medium、暗号化 gp3 50 GiB、Swap 4 GiB。外向き通信用のパブリック IPv4 を付与する。
SSH を使う場合は接続元の固定グローバル IPv4 1 件だけに TCP 22 を許可する。3100 と 5432 は公開しない。
東京リージョンの EC2 キーペアを用意する。秘密鍵は手元だけで管理し、Git、Terraform 変数、EC2 にコピーしない。
手元に Terraform 1.7 以上、AWS CLI、Session Manager plugin、対象 AWS アカウントの権限を用意する。

```sh
cd infra/terraform
terraform init
cp terraform.tfvars.example terraform.tfvars
# subnet_id、key_name、client_ip（/32 なし）を実値に変更。SSM 専用なら ssh ブロックを削除。
terraform plan -out=host.tfplan
# 内容・費用を確認してから実行
terraform apply host.tfplan
# Secrets Manager の初期値を登録する。空のシークレットに対して初回だけ実行。
SECRET_ARN=$(terraform output -raw secret_arn)
bash ../../scripts/init-secret.sh
echo "$SECRET_ARN"  # EC2 で使う ARN。秘密値は表示しない
HOST_IP=$(terraform output -raw public_ip)
KEY="$HOME/.ssh/iq-product-agents.pem"  # 実際の秘密鍵に変更
chmod 400 "$KEY"
ssh -i "$KEY" -o IdentitiesOnly=yes -L 127.0.0.1:3100:127.0.0.1:3100 "ubuntu@$HOST_IP"
```

初回接続ではホスト鍵の指紋を EC2 コンソールのシステムログ等と照合する。
SSH 接続中は http://localhost:3100 から管理画面を開ける。手元の 3100 番は空けておく。
停止・起動後は EC2 の IP が変わり得るので Terraform の状態を更新するか、EC2 コンソールで再確認する。
接続元 IP の変更はセキュリティグループに反映できるが、key_name の変更は EC2 再作成になるため初回に指定する。

初回起動時に cloud-init が Docker、Compose、Git、Make、Python と Swap を設定する。
EC2 のシェルで以下を実行する。Git リモートがある場合の例。非公開の場合は読み取り専用の認証を別途用意する。
ローカルの .env や Terraform state は転送しない。

```sh
sudo cloud-init status --wait
cd /opt/iq-product-agents
sudo -u ubuntu git clone "リポジトリURLに置換" .
make test
sudo /usr/bin/python3 scripts/ec2.py "上で取得したシークレットARNに置換"
sudo docker ps
curl -fsS http://localhost:3100/api/health
```

Git のリモートがない場合、上記の git clone の代わりに、cloud-init 完了後に手元のリポジトリ直下から次を実行する。
KEY と HOST_IP は SSH 接続時と同じ値を使う。

```sh
tar cf - Makefile compose.yaml .env.example agents/ads-monitoring/AGENTS.md \
  scripts/*.py services/ads/*.py services/ads/sample.json infra/terraform/setup.sh | \
  ssh -i "$KEY" "ubuntu@$HOST_IP" 'tar xf - -C /opt/iq-product-agents'
```

### 秘密情報の扱い

- ローカルは 1Password、EC2 は Secrets Manager。Terraform はシークレットの入れ物と権限だけを作る。
  初期登録は手元の AWS 権限（DescribeSecret、PutSecretValue）で行う。EC2 ロールの Secrets Manager 権限は対象 ARN の GetSecretValue のみ。
- EC2 では make up の代わりに scripts/ec2.py を使う。取得した 3 値を Compose のプロセス環境へ渡し、平文の .env は生成しない。
  コンテナ設定には値が残るため、Docker 操作権限と root 権限を制限する。docker inspect や compose config の出力を共有しない。
- シークレットの再生成は DB パスワードと署名鍵の不一致を起こす。初期登録は繰り返さない。
  更新時は DB 側の変更とコンテナの再作成を調整する。自動ローテーションは未設定。
- 広告媒体、Claude Code、Codex のキーはこのシークレットに混ぜない。各連携の実装時に実行権限ごとに用意する。

### 予備の接続手段（SSM）

SSH が使えない場合は手元の infra/terraform から次を実行し、セッション中に http://localhost:3100 を開く。
ローカル版を起動中なら先に停止する。

```sh
aws ssm start-session --region ap-northeast-1 --target "$(terraform output -raw instance_id)"
# 以降は別ターミナルで実行
aws ssm start-session --region ap-northeast-1 \
  --target "$(terraform output -raw instance_id)" \
  --document-name AWS-StartPortForwardingSession \
  --parameters '{"portNumber":["3100"],"localPortNumber":["3100"]}'
```

- 4 GiB での使用量は `sudo docker stats --no-stream` と `free -h` で確認する。
  メモリ不足が続く場合は terraform.tfvars に `instance_type = "t3.large"` を追加して plan を確認する。変更時は停止を伴う。
- 初回の AMI を維持し、意図しないインスタンス破棄を防止している。OS 更新とバックアップは別途運用する。
  破棄する場合はデータを退避してから prevent_destroy を解除する。停止中も EBS などは課金対象。
- セットアップスクリプトの変更は既存ホストに自動適用されない。必要時は内容を確認しホスト上で `sudo bash infra/terraform/setup.sh` を実行する。

参考 [Paperclip Docker](https://docs.paperclip.ing/reference/deploy/docker/) ・ [SSM セッション](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-sessions-start.html)
