#!/usr/bin/env bash
# Sandbox test on one Linux machine: Nginx weighting/failover (loopback backends) and backup.sh.
# Needs nginx, rsync, python3, curl. Uses ports 18080-18083.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d); chmod 755 "$tmp"; pids=()
trap 'kill "${pids[@]}" 2>/dev/null || true; nginx -c "$tmp/n.conf" -s stop 2>/dev/null || true; rm -rf "$tmp"' EXIT

for i in "A 18081" "B 18082" "C 18083"; do
    read -r n p <<<"$i"; mkdir "$tmp/$n"; echo "$n" >"$tmp/$n/index.html"
    python3 -m http.server "$p" -b 127.0.0.1 -d "$tmp/$n" >/dev/null 2>&1 & pids+=($!)
done
sed -e 's/10\.0\.0\.6:80/127.0.0.1:18081/; s/10\.0\.0\.8:80/127.0.0.1:18082/; s/10\.0\.0\.9:80/127.0.0.1:18083/' \
    -e 's/listen 80 /listen 127.0.0.1:18080 /; /listen \[::\]/d; /^user /d; /modules\/\*\.conf/d' \
    -e "s#/run/nginx.pid#$tmp/nginx.pid#; s#/var/log/nginx/#$tmp/#g" configs/nginx/nginx.conf >"$tmp/n.conf"
nginx -t -c "$tmp/n.conf" 2>&1 | tail -1
nginx -c "$tmp/n.conf"; sleep 1
hit() { for _ in {1..10}; do curl -sf http://127.0.0.1:18080/; done | sort | uniq -c | xargs; }
echo "weighting, 10 requests: $(hit)"
kill "${pids[0]}"; sleep 1
echo "server A stopped, 10 requests: $(hit)"

mkdir "$tmp/src"; echo one >"$tmp/src/file1.txt"; echo two >"$tmp/src/file2.txt"
bk() { SOURCE="$tmp/src/" DEST="$tmp/bk" bash scripts/backup.sh >/dev/null; }
bk; sleep 1.1; echo changed >"$tmp/src/file2.txt"; mkdir "$tmp/bk/backup_2000-01-01_00-00-00"; bk
s=("$tmp"/bk/backup_*)
echo "snapshots after retention: ${#s[@]}"
[[ ${s[0]}/file1.txt -ef ${s[1]}/file1.txt ]] && echo "unchanged file is hard-linked: yes"
echo "old version kept: $(cat "${s[0]}/file2.txt"), new: $(cat "${s[1]}/file2.txt")"
if SOURCE="$tmp/missing/" DEST="$tmp/bk" bash scripts/backup.sh >/dev/null 2>&1; then echo "failed source: NOT detected"; else
    s=("$tmp"/bk/backup_*); echo "failed source: non-zero exit, snapshots still ${#s[@]}"; fi
