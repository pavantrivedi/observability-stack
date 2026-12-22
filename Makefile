.PHONY: help check up down smoke

# Each routing case names the receiver an alert with those labels must reach.
ROUTE_TEST := amtool config routes test --config.file=alertmanager/alertmanager.yml --verify.receivers

help: ## List targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-8s %s\n", $$1, $$2}'

check: ## Validate configs, unit-test the alert rules and test the routes (needs promtool and amtool)
	yamllint -c .yamllint.yml .
	promtool check config prometheus/prometheus.yml
	promtool check rules prometheus/rules/*.yml
	promtool test rules prometheus/tests/*.yml
	amtool check-config alertmanager/alertmanager.yml
	$(ROUTE_TEST)=oncall-page alertname=ErrorBudgetBurnFast severity=page slo=availability
	$(ROUTE_TEST)=ticket-queue alertname=ErrorBudgetBurnDaily severity=ticket slo=availability
	$(ROUTE_TEST)=ticket-queue alertname=HostHighCpu severity=warning
	$(ROUTE_TEST)=catch-all alertname=NoSeverityLabel

up: ## Start the stack (creates .env from the example on first run)
	@test -f .env || { cp .env.example .env; echo "created .env, edit the Grafana password"; }
	docker compose --env-file .env up -d

down: ## Stop the stack and delete its data
	docker compose down -v

smoke: ## End-to-end check of a running stack
	@set -a; . ./.env; set +a; ./scripts/smoke-test.sh
