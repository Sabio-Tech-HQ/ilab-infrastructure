#!/bin/bash
# Nightly Proxmox guest backup -> Proxmox Backup Server (PBS).
# Runs as root on proxmox-01 (cron). Backs up every VM/CT except templates.
# Retention: daily/weekly/monthly per KEEP_* below.
#
# Prereqs (run once):
#   pvesm add pbs --server <pbs-host> --username root@pam --password <pw> --storage pbs
#   Or add PBS storage via the Proxmox UI / pvesm set pbs --enabled 1
#
# Prune old Proxmox-era archives first if NAS is full:
#   vzdump --prune-backups keep-last=5 <vmid> --storage jtnas-archive   (manual)

KEEP_DAILY=7
KEEP_WEEKLY=4
KEEP_MONTHLY=1
PBS_STORAGE=pbs
LOG=/var/log/pbs-backup.lock
LOCK=/var/lock/pbs-backup.lock

exec 9>"$LOCK"
flock -n 9 || exit 0

log() { echo "$(date -u +'%F %T') $*" | tee -a "$LOG"; }
[ -f "$LOG" ] && [ $(stat -c%s "$LOG") -gt 10000000 ] && tail -n 2000 "$LOG" > "$LOG.new" && mv "$LOG.new" "$LOG"

log "=== PBS backup start"

# Prune redundant OpenStack-era archives from NAS to free space (one-time cleanup)
if [ -d /mnt/pve/jtnas-backups/openstack ]; then
    log "Pruning Dec-6 OpenStack archives on jtnas-archive"
    find /mnt/pve/jtnas-backups/openstack -maxdepth 1 -type d -name "2026-12-0[1-9]" -exec rm -rf {} + 2>/dev/null
fi

# Verify PBS storage is online
if ! pvesm status --storage "$PBS_STORAGE" 2>/dev/null | grep -q "$PBS_STORAGE"; then
    log "FATAL: PBS storage $PBS_STORAGE not found/online"
    exit 1
fi

# Get all VMs and CTs, skip templates
pvesh get /cluster/resources --type vm --output-format json 2>/dev/null | \
python3 -c "
import json,sys
for r in json.load(sys.stdin):
    if r['type'] in ('qemu','lxc') and not r.get('name','').endswith('-template'):
        print(r['vmid'], r['type'])
" | while read -r VMID TYPE; do
    log "Backup $TYPE $VMID -> $PBS_STORAGE"
    if vzdump "$VMID" --storage "$PBS_STORAGE" --compress zstd --mode snapshot \
        --retention daily="$KEEP_DAILY" --retention weekly="$KEEP_WEEKLY" --retention monthly="$KEEP_MONTHLY" \
        2>>"$LOG"; then
        log "OK $TYPE $VMID"
    else
        log "FAIL $TYPE $VMID"
    fi
done

log "=== PBS backup done"
