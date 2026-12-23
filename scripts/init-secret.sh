#!/bin/bash
# Run from the workstation after terraform apply.
set -euo pipefail
cd "$(dirname "$0")/.."
arn=$(terraform -chdir=infra/terraform output -raw secret_arn)
versions=$(aws secretsmanager describe-secret --region ap-northeast-1 \
  --secret-id "$arn" --query VersionIdsToStages --output json)
if ! python3 -c 'import json,sys; sys.exit(bool(json.load(sys.stdin)))' <<<"$versions"; then
    echo "Secret already initialized or metadata unavailable. No changes made." >&2
    exit 1
fi
python3 scripts/setup.py --json | aws secretsmanager put-secret-value \
  --region ap-northeast-1 --secret-id "$arn" --secret-string file:///dev/stdin
