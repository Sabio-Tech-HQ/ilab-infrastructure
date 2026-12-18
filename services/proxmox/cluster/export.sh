#!/bin/bash
# Refresh this directory from the live cluster. Run on devops (it uses devops' root SSH key to the nodes).
# Exports /etc/pve (no secrets: see README.md) and each node's network, hosts and apt sources.
set -euo pipefail
cd "$(dirname "$0")"
NODE_IPS=(10.10.10.101 10.10.10.102 10.10.10.103)
SSH="ssh -o BatchMode=yes -o ConnectTimeout=15"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

rm -rf etc-pve nodes
mkdir -p etc-pve nodes

# Cluster-wide files (identical on every node). In pmxcfs guest configs live under nodes/<node>/;
# they are flattened here to qemu-server/<vmid>.conf and lxc/<vmid>.conf.
$SSH root@${NODE_IPS[0]} 'cd /etc/pve; for f in storage.cfg jobs.cfg datacenter.cfg user.cfg acl.cfg corosync.conf replication.cfg notification.cfg vzdump.cron ha/resources.cfg ha/groups.cfg ha/cfg.fw firewall/cluster.fw virtual-guest/used-guest-ids nodes/*/qemu-server/*.conf nodes/*/lxc/*.conf firewall/*.fw; do [ -f "$f" ] && printf "@@@FILE %s\n" "$f" && cat "$f"; done; true' > "$tmp/pve.txt"

python3 - "$tmp/pve.txt" <<'PY'
import os, sys
cur = None
for line in open(sys.argv[1], encoding="utf-8", errors="replace"):
    if line.startswith("@@@FILE "):
        parts = line[len("@@@FILE "):].strip().split("/")
        rel = "/".join(parts[-2:]) if parts[0] == "nodes" else "/".join(parts)
        cur = os.path.join("etc-pve", rel)
        os.makedirs(os.path.dirname(cur), exist_ok=True)
        open(cur, "w").close()
    elif cur:
        open(cur, "a", encoding="utf-8").write(line)
PY

# A VM's cloud-init password is a secret even in its hashed form.
sed -i -E 's/^(cipassword:).*/\1 <redacted>/' etc-pve/qemu-server/*.conf

for ip in "${NODE_IPS[@]}"; do
    name=$($SSH root@"$ip" hostname)
    d="nodes/$name"
    mkdir -p "$d/etc/apt"
    $SSH root@"$ip" 'tar czf - -C / etc/network/interfaces etc/hosts etc/hostname' | tar xzf - -C "$d"
    $SSH root@"$ip" 'tar czf - -C /etc/apt sources.list.d' | tar xzf - -C "$d/etc/apt"
    $SSH root@"$ip" pveversion > "$d/pveversion.txt"
done

date -u +%Y-%m-%dT%H:%M:%SZ > SNAPSHOT
echo "exported $(find etc-pve nodes -type f | wc -l) files at $(cat SNAPSHOT); review with: git status && git diff"
