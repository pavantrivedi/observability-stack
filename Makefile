.PHONY: help check up down smoke

help: ## List targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-8s %s\n", $$1, $$2}'

check: ## Validate configs and unit-test the alert rules (needs promtool and amtool)
	yamllint -c .yamllint.yml .
	promtool check config prometheus/prometheus.yml
	promtool check rules prometheus/rules/*.yml
	promtool test rules prometheus/tests/*.yml
	amtool check-config alertmanager/alertmanager.yml

up: ## Start the stack (creates .env from the example on first run)
	@test -f .env || { cp .env.example .env; echo "created .env, edit the Grafana password"; }
	docker compose --env-file .env up -d

down: ## Stop the stack and delete its data
	docker compose down -v

smoke: ## End-to-end check of a running stack
	@set -a; . ./.env; set +a; ./scripts/smoke-test.sh
