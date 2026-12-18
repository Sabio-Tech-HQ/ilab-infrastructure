# `pve-ha-cluster` — live configuration export

A snapshot of the cluster as it runs, taken from devops with `./export.sh` (timestamp in `SNAPSHOT`). It documents the cluster; nothing here is applied automatically.

## Layout

- `etc-pve/` — the cluster-wide files from `/etc/pve`, identical on every node:
  - `storage.cfg` (storages; `pbs` = Proxmox Backup Server at 10.10.10.241), `jobs.cfg` (backup jobs)
  - `datacenter.cfg`, `user.cfg` and `acl.cfg` (users, API-token *names*, roles), `corosync.conf`
  - `ha/resources.cfg` (which guests HA manages)
  - `qemu-server/<vmid>.conf` and `lxc/<vmid>.conf` — every VM and container
- `nodes/proxmox-0N/` — per node: `etc/network/interfaces`, `etc/hosts`, `etc/hostname`, the apt sources in `etc/apt/`, `pveversion.txt`

## Deliberately left out

Everything under `/etc/pve/priv` (storage passwords, API-token secrets, SSL keys), `notification-priv.cfg`, node SSL keys, Ceph keyrings, and the `cipassword:` line of VMs 112, 128 and 129, which `export.sh` replaces with `<redacted>`.

## Refresh

Run `./export.sh` on devops, review `git diff`, commit. The script only reads from the nodes.

## Rebuild notes

In PVE 9, guest configs are stored under `/etc/pve/nodes/<node>/<type>/<vmid>.conf`; `/etc/pve/qemu-server` and `/etc/pve/lxc` are only symlinks to the local node's directories, which is why the export flattens the `nodes/*` paths.
