# Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| 502 from Nginx | SELinux, backend down, or backend firewalld | Check `/var/log/nginx/error.log`; set the SELinux boolean |
| 503 from Nginx under load | Rate limit (20 requests/s per client) | Adjust `limit_req_zone` |
| Backup: permission denied (publickey) | Wrong key, account or file mode | Check `authorized_keys` and `journalctl -u sshd` on Server A |
| Backup: connection timed out | Firewall rule order | Put the SSH allow above the private-network block |
| Internal site goes through the proxy | Bypass not set | Add 10.0.0.0/24 to the Squid destination bypass |
| Blocked site still loads | HTTPS, or SquidGuard not applied | HTTPS is not filtered; press Apply in SquidGuard |
| Limiter has no effect | Not attached to the internet rules, or old states | Check In/Out pipes and reset states |
