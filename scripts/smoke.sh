#!/bin/bash
set -eu
export POSTGRES_PASSWORD BETTER_AUTH_SECRET PAPERCLIP_TOOL_ACTION_SIGNING_SECRET
POSTGRES_PASSWORD=$(openssl rand -hex 32)
BETTER_AUTH_SECRET=$(openssl rand -hex 32)
PAPERCLIP_TOOL_ACTION_SIGNING_SECRET=$(openssl rand -hex 32)
export COMPOSE_PROJECT_NAME="iq-product-agents-smoke-$$"
trap 'docker compose --env-file /dev/null down --volumes' EXIT
docker compose --env-file /dev/null up -d db paperclip
for i in {1..90}; do
    if curl -fsS http://127.0.0.1:3100/api/health 2>/dev/null; then
        exit 0
    fi
    sleep 2
done
docker compose --env-file /dev/null ps
exit 1
