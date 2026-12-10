# PACS portal — pacs.sabiotechhq.com

Demo PACS web app (github.com/Sabio-Tech-HQ/pacs; called `pacs-ui` until December 2026). Fictitious data only.

## Pieces

| Piece | Where | Defined in |
|---|---|---|
| Source database `pacs` | home Patroni cluster (10.10.10.200), the only place writes happen | `services/databases-postgres` (terraform role + database, pg_hba rule) |
| Hourly study feed | `airflow-01` LXC (CT 356, 10.10.10.210), DAG runs at :05 | `services/airflow`, DAG and generator in the pacs repo (`airflow/`, `backend/seed/`) |
| AWS replica `pacs` | RDS `sabio-shared-pg18`, PostgreSQL logical replication (subscription `pacs_from_home`, publication `pacs_to_aws`) | created by hand 2026-12-10; credentials in Vaultwarden `RDS pacs (PostgreSQL)` |
| Web app | EC2 `~/pacs`, docker compose project `pacs`, images built natively there (the EC2 is arm64) | pacs repo `docker-compose.prod.yaml` |
| Gateway | EC2 nginx, this vhost, proxying to 127.0.0.1:8097 | `nginx-pacs.sabiotechhq.com` |

RDS pulls from the home cluster over the WireGuard tunnel, source addresses preserved (172.31.0.0/16).
That needs two things that did not exist before 2026-12-10: EC2 security group rule TCP 5432 from
172.31.0.0/16 (sg-033773d714fd6a314) and a pg_hba rule on the cluster for role `pacs_repl`.

The web app logs in as `pacs_web`, read-only (SELECT on the pacs tables; no access to other databases).

## Redeploy the web app

```bash
# from devops, after the change is on GitHub
git -C ~/pacs pull --ff-only
rsync -az --delete --exclude=.git --exclude=frontend/node_modules --exclude=__pycache__ --exclude=.env \
  -e "ssh -i ~/.ssh/sabio.pem" ~/pacs/ ubuntu@34.200.25.124:~/pacs/
ssh -i ~/.ssh/sabio.pem ubuntu@34.200.25.124 \
  'cd ~/pacs && docker compose -f docker-compose.prod.yaml build --quiet && docker compose -f docker-compose.prod.yaml up -d --remove-orphans'
```

`~/pacs/.env` on the EC2 (mode 600) holds `DATABASE_URL`. Recreate it from Vaultwarden if ever lost.

## Things to know

- Schema changes are not replicated. A new Flyway migration must be applied on the home cluster
  (`pacs-migrations` image, built from `backend/migrations`) and again on RDS.
- The replication slot is not carried across a Patroni failover. If the cluster primary changes,
  the subscription stops: on RDS `ALTER SUBSCRIPTION pacs_from_home DISABLE; DROP SUBSCRIPTION pacs_from_home;`
  then create it again with `copy_data = false` (as `sabioadmin`, then `ALTER SUBSCRIPTION ... OWNER TO pacs_app`).
- The vhost sends `X-Robots-Tag: noindex, nofollow` so search engines do not list a site full of
  fake patient names. Remove that header to make it indexable.
- Certificate: Let's Encrypt via the certbot nginx plugin, renews automatically.
- The app's API docs are public at /api/docs (read-only API).
