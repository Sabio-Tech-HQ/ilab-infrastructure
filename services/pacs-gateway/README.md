# PACS portal — pacs.sabiotechhq.com

Demo PACS web app (github.com/Sabio-Tech-HQ/pacs; called `pacs-ui` until December 2026). Fictitious data only.

## Pieces

| Piece | Where | Defined in |
|---|---|---|
| Source database `pacs` | home Patroni cluster (10.10.10.200), the only place writes happen | `services/databases-postgres` (terraform role + database, pg_hba rule) |
| Hourly study feed | `airflow-01` LXC (CT 356, 10.10.10.210), DAG runs at :05 | `services/airflow`, DAG and generator in the pacs repo (`airflow/`, `backend/seed/`) |
| Web app | EC2 `~/pacs`, docker compose project `pacs`, images built natively there (the EC2 is arm64) | pacs repo `docker-compose.prod.yaml` |
| Gateway | EC2 nginx, this vhost, proxying to 127.0.0.1:8097 | `nginx-pacs.sabiotechhq.com` |
The web app logs in as `pacs_web`, read-only (SELECT on the pacs tables; no access to other databases).

The home→RDS replication that used to feed the RDS copy is **retired** (2026-12-16): the subscription,
publication, slot and the DAG's replication check were removed. The RDS `pacs` database is a frozen copy.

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

- The vhost sends `X-Robots-Tag: noindex, nofollow` so search engines do not list a site full of
  fake patient names. Remove that header to make it indexable.
- Certificate: Let's Encrypt via the certbot nginx plugin, renews automatically.
- The app's API docs are public at /api/docs (read-only API).