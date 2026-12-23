# pg-managed-01 — shared PostgreSQL (VM 200)

**10.10.10.200** · PostgreSQL 18.7 (PGDG, Ubuntu 24.04) · 2 vCPU / 4 GB · node proxmox-01 · HA resource
Login: `jthairu` + devops key, passwordless sudo. Postgres runs as the `postgres` system user.

## Origin (2026-12-17 rebuild)

Cloned from `ubuntu-template` (VM 1009) — **not terraform-provisioned** (like every guest on the
restored estate, it was hand-built during the rebuild). Data restored from
`pg-managed-pg_dumpall-20261216.sql` (Dec 16 21:15 UTC) after `locale-gen en_US.UTF-8`.

The dump carried **no role passwords** — they were reset from each app's own config:
`vaultwarden` (from the Vaultwarden VMs' compose), `paperless` + `penpot` (from their containers'
compose), `root` from `~/.config/backup/pg-managed-root.pass`. **`pacs` still has no password**
(only Airflow ever used it, and Airflow no longer exists).

## Databases (verified live 2026-12-23)

| Database | Size | Used by |
|----------|------|---------|
| `pacs`   | 116 MB | PACS imaging (~493K rows, archive-restored) |
| `paperless` | 23 MB | paperless-ngx (CT 355) |
| `penpot` | 13 MB | penpot (CT 352) |
| `vaultwarden` | 10 MB | vaultwarden-01/02/03 (VMs 112/129/128) |
| `postgres` | 7.7 MB | maintenance DB |

Config: `max_connections=300`, scram auth, LAN clients allowed.

## Backups

- `vaultwarden` — dumped **nightly** by `~/bin/secrets-offline-backup` (from this host as root via
  `docker postgres:18`) into the encrypted secrets-offline archive on jtnas
- All DBs — covered by the nightly 02:30 vzdump of VM 200 → PBS (and the weekly Friday export →
  jtnas-backups → offsite S3)

## IaC status

Inventory: `[postgres]` group (`pg-managed-01`). No terraform — the per-service terraform
re-point to the live cluster is pending estate-wide (see AGENTS.md 2026-12-23 notes).
