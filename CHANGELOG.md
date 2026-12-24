# Changelog

## 2026-12-25
### Fixed (in configuration; not yet applied to the VM lab)
- LAN2 web and FTP allows sat above the LAN block, so the block did not cover them.
- No LAN2 rule allowed the backup's SSH connection to Server A.
- The DMZ could reach every zone and the firewall.
- LAN HTTP and HTTPS allows covered the LAN2 zone and the firewall.
- All web servers' test pages claimed "High Capacity - 50%".
- Nginx error page paths did not match.
- Backups used root SSH, lived in /tmp, copied everything each run and aged folders by source time.
- FTP and open-ended ICMP rules removed.
### Changed
- Repository restructured; documentation rewritten; claims about VLANs, deep packet inspection, high availability and Zero Trust removed.
- Screenshots renamed and identifiers masked.
### Added
- Setup scripts, hardened configurations, tests, diagrams, licence and security policy.

## 2026-01
- Lab built and first documentation published.
