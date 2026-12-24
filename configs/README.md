# Configuration

| Path | Host | State |
|---|---|---|
| pfsense/rules-as-built.csv | pfSense | Transcribed from the screenshots |
| pfsense/rules-hardened.csv, settings.md | pfSense | Corrected design, not yet applied to the lab |
| nginx/nginx.conf | 10.0.0.10 | Hardened; tested with local stand-in backends |
| apache/ | 10.0.0.6, .8, .9 | Corrected pages and hardening, not yet applied |
| ssh/ | Server A, DMZ host | Not yet applied |
| backup/ | 192.168.3.6 | Cron and log rotation, not yet applied |

You must supply your own SSH public key where `<REDACTED>` appears.
