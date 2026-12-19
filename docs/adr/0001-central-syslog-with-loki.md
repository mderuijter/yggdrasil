# 0001 — Central syslog with rsyslog, Alloy, Loki and Grafana

## Context

The ISP router can only forward its logs as classic RFC3164 syslog over UDP. There was no place to
collect them, so connected-device events, Wi-Fi association churn and firewall/security events on
the router were only visible in its own small, volatile web log. A collector should be searchable,
able to alert, cheap to run, and able to take more sources (Proxmox host, other realms) later.

Options considered:

- **rsyslog to plain files only** — minimal, but no search UI or alerting.
- **Graylog** — full-featured, but needs MongoDB and OpenSearch (several GB of RAM) for a few MB of
  logs per day.
- **Grafana + Loki with Alloy as the receiver** — light, label-based, same Grafana that the Huginn
  services already target for metrics.

## Decision

A dedicated unprivileged Debian 13 LXC (realm **Vanaheim**) on the home LAN bridge, so house
devices reach it without going through OPNsense. Packages come from Grafana's apt repository; no
Docker.

Pipeline: **rsyslog** (UDP 514) → per-source plain-text archive **and** RFC5424 over TCP on
loopback → **Alloy** (`loki.source.syslog`) → **Loki** (single node, filesystem, loopback only) →
**Grafana** (HTTPS, self-signed).

- rsyslog sits in front because it parses RFC3164 robustly and keeps a grep-able fallback archive
  if Loki is ever unhealthy. Its disk-assisted forward queue buffers while Alloy restarts.
- The `host` label is mapped from the **source IP**, not the hostname inside the message — that
  field is often blank on consumer devices and trivially spoofable.
- Proxmox guest firewall, default DROP: syslog only from the configured source, Grafana and SSH
  only from the existing management IPSet.
- Retention: Loki 90 days, plain-text archive 30 days.

## Consequences

- One more realm to patch; Grafana, Loki and Alloy update through `apt`.
- UDP syslog is unauthenticated and lossy by nature — acceptable for a home router; the firewall
  rule limits who can inject.
- Adding a source means adding it to the guest firewall rule and the source map in the realm's
  Ansible Vault file.
- Alerting (e.g. on new DHCP leases or admin logins) is a follow-up in Grafana, not part of this
  change.
