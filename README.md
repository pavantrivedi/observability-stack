<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/header-dark.svg">
  <img src="docs/assets/header.svg" alt="observability-stack" width="100%">
</picture>

[![ci](https://github.com/pavantrivedi/observability-stack/actions/workflows/ci.yml/badge.svg)](https://github.com/pavantrivedi/observability-stack/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/pavantrivedi/observability-stack)](https://github.com/pavantrivedi/observability-stack/releases)
![license](https://img.shields.io/badge/license-MIT-blue)

A monitoring and alerting stack you can start with one command, built around **SLO-based alerting**:
Prometheus, Alertmanager, Grafana, node-exporter and blackbox-exporter, all configured as code.

The point of this repository is not the containers. It is that the **alert rules are unit-tested**, the
alerts are tied to an error budget instead of raw thresholds, every alert has a runbook, and CI starts the
whole stack and proves an alert travels from Alertmanager to a receiver.

```mermaid
flowchart LR
    subgraph targets[Things being watched]
        node[node-exporter<br/>host metrics]
        bb[blackbox-exporter<br/>synthetic probes]
    end
    node --> prom
    bb --> prom
    prom[Prometheus<br/>recording and alert rules] -->|alerts| am[Alertmanager<br/>routing, grouping, inhibition]
    am -->|severity=page| page[On-call receiver]
    am -->|severity=ticket or warning| ticket[Ticket queue]
    am -->|no known severity| catchall[Catch-all receiver]
    prom --> graf[Grafana<br/>provisioned dashboard]
```

## What it looks like

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/grafana-dark.png">
  <img src="docs/assets/grafana-light.png" alt="The provisioned Grafana dashboard after ten minutes of real data: 6 targets up, 0 down, 0 firing alerts, 100% probe availability, burn rate 0, CPU, memory, disk and probe latency panels." width="100%">
</picture>

Not a mock-up: the [screenshots workflow](.github/workflows/screenshots.yml) starts the stack, lets it collect ten minutes of data,
photographs this dashboard in both themes and commits the images.

## Quick start

```bash
make up       # copies .env.example to .env on first run, then starts the stack
make smoke    # checks that everything works end to end
```

| Service | URL |
| --- | --- |
| Grafana | http://127.0.0.1:3000 (user `admin`, password from `.env`) |
| Prometheus | http://127.0.0.1:9090 |
| Alertmanager | http://127.0.0.1:9093 |

Everything is bound to `127.0.0.1`. It is a local or lab stack: put TLS and authentication in front of it
before exposing it. `make down` stops it and deletes the data.

## How alerting works

**Alerts on budget burn, not on blips.** The availability SLO is 99.9% over 30 days, which leaves an error
budget of 0.1%. Burn rate is how fast that budget is being spent: a burn rate of 1 uses exactly all of it
over the 30 days. The rules use the multi-window, multi-burn-rate method from the Google SRE Workbook:

| Alert | Burn rate | Windows | Budget spent | Action |
| --- | --- | --- | --- | --- |
| `ErrorBudgetBurnFast` | 14.4 | 1h and 5m | 2% in 1h | Page |
| `ErrorBudgetBurnSlow` | 6 | 6h and 30m | 5% in 6h | Page |
| `ErrorBudgetBurnDaily` | 3 | 1d and 2h | 10% in 1d | Ticket |
| `ErrorBudgetBurnSteady` | 1 | 3d and 6h | 10% in 3d | Ticket |

The long window proves the problem is real and the short window proves it is still happening, so alerts fire
quickly and also clear quickly after recovery. A test in `prometheus/tests` covers exactly that.

**Routing.** Pages are grouped after 10 seconds and repeated hourly. Tickets are held outside working hours
(Monday to Friday, 09:00 to 18:00 Asia/Kolkata) and delivered when the window opens. Warnings go to the same
ticket queue straight away, because a disk that will fill in four hours cannot wait for Monday. An alert with
no known severity reaches a catch-all receiver instead of being dropped. Inhibition rules stop a down target
from also raising its slower symptoms, and stop a page from also opening the matching ticket.

**Runbooks.** Every alert links to `docs/runbooks.md`: what it means, how bad it is, what to check first.

## What CI checks

| Check | Tool |
| --- | --- |
| Prometheus config and rule syntax | `promtool check config`, `promtool check rules` |
| **Alert and recording rule behaviour** | `promtool test rules` against `prometheus/tests/` |
| Alertmanager config | `amtool check-config` |
| **Alert routing**: page, ticket, warning and unlabelled alerts reach the right receiver | `amtool config routes test` |
| YAML, shell and dashboard JSON | `yamllint`, `shellcheck`, `json.tool` |
| The stack really starts | `docker compose up`, then `scripts/smoke-test.sh` |

The smoke test waits for every component, checks the rule groups loaded, waits for both probes to succeed,
confirms the Grafana datasource and dashboard are provisioned, then posts a synthetic page and confirms it
arrives at the receiver through the route.

## Honest limits

- The SLI is a **synthetic probe** against the stack's own endpoints, which is a stand-in. For a real service,
  replace the recording rules with a request-based error ratio (for example 5xx over all requests). The
  alerts, routing and tests do not need to change.
- The receivers are a **webhook echo**. In production use Slack, PagerDuty or Opsgenie, with secrets in files
  (`api_url_file`, `routing_key_file`), never in the repository.
- Single instance of each component, no high availability, no long-term storage. For that, look at
  Thanos, Mimir or a managed service.

## Layout

```text
prometheus/   prometheus.yml, rules/ (SLO and infrastructure), tests/ (promtool unit tests)
alertmanager/ routing, grouping and inhibition
blackbox/     probe modules
grafana/      provisioned datasource, dashboard provider and the overview dashboard
docs/         runbooks
scripts/      end-to-end smoke test
```

## Changelog

[CHANGELOG.md](CHANGELOG.md) records what changed in each release.

## License

MIT
