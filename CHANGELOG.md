# Changelog

All notable changes to this project are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- Header image in light and dark variants, and Dependabot for GitHub Actions and the Compose images.
- A CI workflow that photographs the Grafana dashboard from a live stack.
- A `working-hours` time interval (Monday to Friday, 09:00 to 18:00 Asia/Kolkata). Ticket notifications are
  held outside it and delivered when it opens, as the README describes.
- Alertmanager route tests (`amtool config routes test --verify.receivers`) in CI and `make check`: page,
  ticket, warning and unlabelled alerts must each reach the expected receiver.

### Fixed

- `severity=warning` alerts (`HostHighCpu`, `HostHighMemory`, `HostDiskWillFillIn4h`) matched no route and
  fell through to a receiver with no integrations, so they were never delivered. They now go to the ticket
  queue without waiting for working hours, and the root route is an explicit `catch-all` receiver.
- The screenshots workflow rebases onto `main` before pushing, so a commit that lands during its ten-minute
  wait no longer makes the push fail.

### Changed

- CI installs promtool 3.17.0 and amtool 0.35.1, the same versions as the Prometheus and Alertmanager images
  in `docker-compose.yml`.
- Every GitHub Action is pinned to a full commit SHA, with the version in a comment for Dependabot.

### Removed

- The contributing guide, security policy, code of conduct, issue and pull request templates and CODEOWNERS
  added earlier in this cycle.

## [1.0.0] - 2026-12-16

First tagged release. See the [release notes](https://github.com/pavantrivedi/observability-stack/releases/tag/v1.0.0).

[Unreleased]: https://github.com/pavantrivedi/observability-stack/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/pavantrivedi/observability-stack/releases/tag/v1.0.0
