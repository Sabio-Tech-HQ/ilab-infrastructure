# iLab Infrastructure

Infrastructure as code and configuration for the Sabio Tech home lab, run from `devops` (10.10.10.216, VM 136).

## Current estate: `pve-ha-cluster`

Three Proxmox VE 9.3 nodes, `proxmox-01|02|03` at 10.10.10.101|102|103, with one Ceph pool (`ceph-vm`, 3x replicated) holding every guest disk and HA enabled for every guest. Guests back up nightly to Proxmox Backup Server (VM 900, datastore `nas-datastore` on the NAS). NAS shares and the UniFi gateway configuration are copied offsite to S3 nightly from devops (`~/bin/s3-backup.py` there).

The cluster was rebuilt by hand on 2026-12-17, so its configuration is **exported to git, not provisioned from it**:

- `services/proxmox/cluster/` — a plain-text export of `/etc/pve` (storage, backup jobs, users and ACLs, HA resources, every VM and container config) plus each node's network and apt sources. `services/proxmox/cluster/export.sh` refreshes it; its README lists what is deliberately left out.

## Everything else under `services/` is the first-build record

`services/<name>/` holds the Terraform and Ansible that created each guest of the previous estate during 2026. None of it has been applied since the rebuild, and several of those guests no longer exist. Treat it as a record of how a guest was built, not as the state of the cluster. The same goes for `ansible/`, `terraform/`, `INFRASTRUCTURE_DOCUMENTATION.md` and the git-ignored `inventory.ini`.

Still current: `services/wireguard/` (the site-to-site tunnel to AWS) and `services/*-gateway/` (the EC2 nginx vhosts in front of the public names).

## Secrets

None belong in this repository. `*.tfvars`, Terraform state, keys and `.env` files are ignored, and the one tracked `secrets.yml` is ansible-vault encrypted. Credentials live in Vaultwarden (`~/bin/vw '<item>'` on devops), in `ansible/vaults/legacy-vault.yml`, or in files under `~/.config` on devops; `~/bin/secrets-to-vault`, `~/bin/infra-secrets-to-vault` and `~/bin/ssh-keys-to-vault` copy them to the vault.
