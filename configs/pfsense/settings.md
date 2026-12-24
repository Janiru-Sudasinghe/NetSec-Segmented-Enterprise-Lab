# pfSense settings for the hardened design

Enter these in the web GUI. They are written from the design and have not been applied to the lab yet.

## Aliases (Firewall > Aliases)
| Alias | Value |
|---|---|
| ADMIN | 192.168.3.6 |
| LB | 10.0.0.10 |
| SERVER_A | 10.0.0.6 |
| PRIVATE | 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 |

`FIREWALL` in the CSV means the built-in "This Firewall (self)". `FW_LAN`, `FW_LAN2` and `FW_DMZ` mean that interface's address.

## Rules
Enter `rules-hardened.csv` top to bottom; the first match wins. Name OPT1 as LAN2 and OPT2 as DMZ. Turn on logging for block rules. Disable "Default allow LAN to any" (IPv4 and IPv6) if present. Keep the anti-lockout rule until admin access from 192.168.3.6 is confirmed.

## Squid (Services > Squid Proxy Server)
- Transparent HTTP proxy on LAN2 only.
- Bypass proxy for destination 10.0.0.0/24, so internal web traffic is controlled by the firewall rules.
- Enable access logging. HTTPS is not intercepted.

## SquidGuard (Services > SquidGuard Proxy Filter)
- Target category `BadSites`: add the domains you want blocked.
- Common ACL: `BadSites` = deny, default access = allow. Press Apply after every change.

## Limiters (Firewall > Traffic Shaper > Limiters)
| Limiter | Bandwidth | Mask | Attach to the LAN2 internet pass rules |
|---|---|---|---|
| LAN2_Upload | 160 Kbit/s | Source address | In pipe |
| LAN2_Download | 160 Kbit/s | Destination address | Out pipe |

Attach limiters to the two internet rules only, so backups are not throttled.

## General
Change the default admin password, keep the GUI on HTTPS, and export `config.xml` to a private place. Never commit it: it holds password hashes and keys.
