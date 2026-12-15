# Runbooks

Every alert links here through its `runbook_url` annotation. Each entry answers three questions:
what is happening, how bad it is, and what to do first.

## ErrorBudgetBurnFast

**Page.** The service is failing hard enough to spend 2% of the 30-day error budget in one hour.

1. Open the *Observability overview* dashboard. Is the probe failing for one target or all of them?
2. Check what changed in the last hour: a deploy, a config change, a dependency incident.
3. If a deploy caused it, roll back first and investigate afterwards.
4. Probe the target by hand: `curl -si <instance>`. Confirm whether the failure is real or the probe is wrong.
5. Post a status update, then write the timeline as you go.

## ErrorBudgetBurnSlow

**Page.** 5% of the budget is gone over six hours. Slower than a hard outage but still real, often a
partial failure such as one bad replica or an intermittent dependency.

1. Look for a pattern: one instance, one zone, one time of day.
2. Compare error rate with latency and saturation (CPU, memory, connections).
3. Mitigate, for example by draining a bad instance, then open a ticket for the root cause.

## ErrorBudgetBurnDaily

**Ticket.** 10% of the budget has gone in a day. No page, but someone should look during working hours.
Find the cause, fix it, and decide whether to pause risky changes until the burn stops.

## ErrorBudgetBurnSteady

**Ticket.** The service is on course to miss its SLO this month. Review recent changes and the top
error sources, then agree a reliability fix with the owning team.

## InstanceDown

**Page.** Prometheus cannot scrape a target. The target may be down, or the network path may be broken.

1. Is the process or container running? `docker compose ps`, or the equivalent for your platform.
2. Open the target's `/metrics` URL from the Prometheus host.
3. Check the target's logs for a crash loop or an out-of-memory kill.
4. While it is down, related warnings are inhibited by Alertmanager, so fix this one first.

## HostHighCpu

**Warning.** CPU above 85% for ten minutes. Find the busy process (`top`, `pidstat`) and decide
between fixing the cause and adding capacity.

## HostHighMemory

**Warning.** Under 10% of memory is available. Check for a leak (steadily rising usage) against a
legitimate workload increase. Out-of-memory kills in `dmesg` confirm it has already hurt.

## HostDiskWillFillIn4h

**Warning.** The one-hour trend says a filesystem will be full within four hours.

1. Find the growth: `du -xh --max-depth=2 <mountpoint> | sort -h | tail`.
2. Usual suspects: logs without rotation, container images and volumes, core dumps, temp files.
3. Free space safely, then fix the source so it stops coming back.
