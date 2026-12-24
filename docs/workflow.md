# Traffic and backup workflow

**Web request:** client → pfSense LAN2 rules → Nginx (10.0.0.10) → Server A, B or C. Internal web traffic bypasses the proxy. Internet HTTP passes through Squid and SquidGuard.

**Failover:** after three failed attempts Nginx skips a backend for 15 seconds.

**Backup:** cron → `backup.sh` → SSH with a read-only key → new snapshot → `latest` link updated → old snapshots purged. A failed transfer leaves earlier snapshots untouched.
