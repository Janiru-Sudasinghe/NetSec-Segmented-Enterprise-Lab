#!/usr/bin/env bash
# Incremental snapshot backup of Server A:/data with hard links and age-based retention.
# Server side is restricted by rrsync, so the remote path is relative to /data.
set -euo pipefail
umask 077

SOURCE=${SOURCE:-backup@10.0.0.6:./}
DEST=${DEST:-/var/backups/enterprise-lab}
RETENTION_DAYS=${RETENTION_DAYS:-7}
SSH_KEY=${SSH_KEY:-/root/.ssh/backup_ed25519}

log() { printf '%s %s\n' "$(date '+%F %T')" "$*"; }

[[ $RETENTION_DAYS =~ ^[0-9]+$ ]] || { log "ERROR RETENTION_DAYS must be a number"; exit 2; }
mkdir -p "$DEST"

exec 9>"$DEST/.lock"
flock -n 9 || { log "ERROR another backup is running"; exit 1; }

stamp=$(date +%Y-%m-%d_%H-%M-%S)
final="$DEST/backup_$stamp"
partial="$DEST/.partial_$stamp"
[[ ! -e $final ]] || { log "ERROR $final already exists"; exit 1; }
trap 'rm -rf -- "$partial"' EXIT

opts=(-a --delete)
if [[ -d $DEST/latest ]]; then
    opts+=(--link-dest="$(readlink -f "$DEST/latest")")
fi
if [[ $SOURCE == *:* ]]; then
    opts+=(-z -e "ssh -i $SSH_KEY -o BatchMode=yes -o ConnectTimeout=10")
fi

log "INFO starting backup from $SOURCE"
rsync "${opts[@]}" "$SOURCE" "$partial/" || { log "ERROR rsync failed; earlier snapshots are unchanged"; exit 1; }

mv -- "$partial" "$final"
ln -sfn "backup_$stamp" "$DEST/latest"
log "OK snapshot $final"

# Age comes from the folder name, because rsync -a copies the source folder's mtime.
cutoff=$(date -d "-$RETENTION_DAYS days" +%Y-%m-%d_%H-%M-%S)
for dir in "$DEST"/backup_*; do
    name=${dir##*/backup_}
    if [[ -d $dir && $name < $cutoff ]]; then
        rm -rf -- "$dir"
        log "INFO purged $dir"
    fi
done
