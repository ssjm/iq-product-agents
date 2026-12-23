.PHONY: setup check test demo demo-docker up down status smoke
COMPOSE = docker compose --env-file /dev/null
OFFLINE = POSTGRES_PASSWORD=unused BETTER_AUTH_SECRET=unused PAPERCLIP_TOOL_ACTION_SIGNING_SECRET=unused $(COMPOSE)

setup:
	python3 scripts/setup.py
test:
	python3 -m unittest discover -s services/ads
	python3 -m unittest discover -s scripts
check: test
	$(OFFLINE) --profile demo config --quiet
	bash -n infra/terraform/setup.sh
	bash -n scripts/init-secret.sh
	bash -n scripts/smoke.sh
demo:
	python3 services/ads/monitor.py services/ads/sample.json
demo-docker:
	$(OFFLINE) run --rm --no-deps ads
up: setup
	op run --env-file=.env -- python3 scripts/local.py
down:
	$(OFFLINE) down
status:
	$(OFFLINE) ps
smoke:
	bash scripts/smoke.sh

.PHONY: check-claude
check-claude:
	$(OFFLINE) exec -T -u node paperclip node --input-type=module < scripts/check-claude.mjs
