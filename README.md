# Segmented Enterprise Network Lab

> A virtual enterprise network with pfSense zone segmentation, web filtering, bandwidth limits, weighted Nginx load balancing and automated rsync backups.

![Status](https://img.shields.io/badge/status-lab%20built-brightgreen) ![License](https://img.shields.io/badge/license-MIT-blue) ![pfSense](https://img.shields.io/badge/pfSense-2.8.1-212121) ![CentOS](https://img.shields.io/badge/CentOS%20Stream-9-262577)

![Animated project flow](assets/diagrams/flow.svg)

## Table of Contents
- [Overview](#overview)
- [Objectives](#objectives)
- [Architecture](#architecture)
- [Workflow](#workflow)
- [Tech Stack](#tech-stack)
- [Repository Structure](#repository-structure)
- [Prerequisites](#prerequisites)
- [Setup Guide](#setup-guide)
- [Configuration](#configuration)
- [Usage](#usage)
- [Detections and MITRE ATT&CK Mapping](#detections-and-mitre-attck-mapping)
- [Testing and Results](#testing-and-results)
- [Screenshots and Demo](#screenshots-and-demo)
- [Troubleshooting](#troubleshooting)
- [Security and Ethics](#security-and-ethics)
- [Lessons Learned](#lessons-learned)
- [Roadmap](#roadmap)
- [References](#references)
- [Author](#author)
- [License](#license)

## Overview
This is my individual project: a small enterprise network built in VMware Workstation, with separate server, client and DMZ zones behind one pfSense firewall. I built the lab in January 2026.

A later review found gaps in the first build, mainly firewall rule order and an open DMZ. This repository therefore keeps two things apart:

| Label | Meaning |
|---|---|
| **As built** | Ran in the VM lab; shown in the screenshots |
| **Hardened** | Corrected configuration in `configs/` and `scripts/`; partly tested in a sandbox, not yet applied to the lab |

## Objectives
- Separate servers, clients and the DMZ, allowing only required traffic.
- Filter and report client web traffic, and limit client bandwidth to 160 Kbit/s.
- Share web requests across three servers in a 50/30/20 ratio.
- Back up Server A daily and keep seven days of restore points.

## Architecture
![Animated 3D architecture diagram](assets/diagrams/architecture.svg)

| Component | Role | Zone and address | Software |
|---|---|---|---|
| pfSense | Firewall, NAT, proxy, limiter | LAN 10.0.0.254, LAN2 192.168.3.254, DMZ 172.16.0.1, WAN by DHCP | pfSense CE 2.8.1 |
| Load balancer | Reverse proxy | LAN 10.0.0.10 | CentOS Stream 9, Nginx |
| Server A | Web backend (weight 5), backup source | LAN 10.0.0.6 | CentOS Stream 9, Apache |
| Server B | Web backend (weight 3) | LAN 10.0.0.8 | CentOS Stream 9, Apache |
| Server C | Web backend (weight 2) | LAN 10.0.0.9 | CentOS Stream 9, Apache |
| Admin client | Testing and backups | LAN2 192.168.3.6 | CentOS Stream 9 |
| DMZ host | Isolated SSH target | DMZ 172.16.0.100 | CentOS Stream 9 |

## Workflow
![Animated 3D workflow diagram](assets/diagrams/workflow.svg)

1. A client on LAN2 requests the web application.
2. pfSense applies the rules of the client's zone.
3. Nginx picks a backend by weight.
4. The chosen Apache server returns the page.
5. Cron starts the backup at 16:30.
6. rsync copies Server A's `/data` over SSH. The hardened script hard-links unchanged files.
7. Snapshots older than seven days are removed.

## Tech Stack
| Tool | Version | Purpose |
|---|---|---|
| VMware Workstation | Not recorded | Virtual machines and host-only networks |
| pfSense CE | 2.8.1 | Firewall and routing |
| Squid package (Squid) | 0.5.3 (6.12) | HTTP proxy |
| SquidGuard package | 1.16.23 | URL filtering |
| LightSquid package | 3.0.7_5 | Proxy reports |
| CentOS Stream | 9 | Server and client OS |
| Nginx, Apache httpd | Distribution packages | Load balancing and web serving |
| Bash, rsync, cron, OpenSSH | Distribution packages | Backup automation |

## Repository Structure
```text
.
├── README.md            this page
├── LICENSE              MIT
├── SECURITY.md          how to report a problem
├── CHANGELOG.md         what changed and why
├── assets/              diagrams, screenshots, demo note
├── configs/             pfSense, Nginx, Apache, SSH, backup
├── detections/          not applicable, with reason
├── scripts/             server setup and backup
├── docs/                setup, workflow, troubleshooting
└── tests/               policy and local tests with results
```

## Prerequisites
- A host able to run seven VMs, with VMware Workstation.
- pfSense CE and CentOS Stream 9 installation images.
- Basic knowledge of IP subnetting, Linux administration and SSH.

## Setup Guide
1. Create three host-only networks without VMware DHCP, plus NAT for WAN.
2. Install pfSense with four adapters and set the interface addresses above.
3. Apply [pfSense settings](configs/pfsense/settings.md) and the hardened rules.
4. Run `scripts/setup_webserver.sh a` (then `b`, `c`) on the web servers.
5. Run `scripts/setup_loadbalancer.sh` on the load balancer.
6. Set up the restricted backup account and cron job.

Commands and a check for each stage are in [docs/setup.md](docs/setup.md).

## Configuration
| File in `configs/` | Controls | Key settings |
|---|---|---|
| [pfsense/rules-hardened.csv](configs/pfsense/rules-hardened.csv) | Zone policy | Specific allows, then private-network blocks, then internet |
| [pfsense/rules-as-built.csv](configs/pfsense/rules-as-built.csv) | Original policy | Kept for comparison |
| [pfsense/settings.md](configs/pfsense/settings.md) | Proxy, filter, limiters | 160 Kbit/s each direction |
| [nginx/nginx.conf](configs/nginx/nginx.conf) | Load balancer | Weights 5/3/2, failover, rate limit |
| [apache/](configs/apache/) | Web servers | Test pages, reduced information disclosure |
| [ssh/](configs/ssh/) | SSH access | Keys only, read-only backup key |
| [backup/](configs/backup/) | Scheduling | 16:30 daily, weekly log rotation |

## Usage
```bash
# From the admin client: ten requests through the load balancer
for i in {1..10}; do curl -s http://10.0.0.10; done

# On the admin client: run a backup now and list restore points
sudo /usr/local/sbin/backup.sh
sudo ls -l /var/backups/enterprise-lab
```

## Detections and MITRE ATT&CK Mapping
Not applicable: this is a preventive network design, and no detection rules were written or tested. The table maps controls to ATT&CK mitigations as a design reference.

| Control | Mitigation ID | Tested result |
|---|---|---|
| Zone separation | M1030 Network Segmentation | Policy simulation |
| Firewall allow and block rules | M1037 Filter Network Traffic | Policy simulation |
| SquidGuard category blocking | M1021 Restrict Web-Based Content | Configured; no block test recorded |
| Snapshot backups | M1053 Data Backup | Lab copy; sandbox snapshot test |

## Testing and Results
**As built, in the VM lab**

| Test | Expected | Actual | Evidence |
|---|---|---|---|
| Ten requests to 10.0.0.10 | A 5, B 3, C 2 | A 5, B 3, C 2 | [screenshot](assets/screenshots/14-weighted-round-robin.png) |
| Download with limiter | No more than about 20 KB/s | 8.28 KB/s at the moment captured | [screenshot](assets/screenshots/11-limiter-wget.png) |
| Backup and rotation | Current copy plus dated copies | Three files copied, two dated folders | [screenshot](assets/screenshots/16-backup-directories.png) |
| Proxy reporting | Daily report | Report for two users | [screenshot](assets/screenshots/09-lightsquid-report.png) |

**Hardened, outside the lab**

| Test | Expected | Actual | Evidence |
|---|---|---|---|
| Rule simulation, as-built rules | Shows the gaps | 5 of 12 checks pass | [results](tests/policy-results.txt) |
| Rule simulation, hardened rules | All pass | 12 of 12 pass | [results](tests/policy-results.txt) |
| Nginx weighting, local backends | 5/3/2 | 5/3/2 | [results](tests/local-results.txt) |
| Nginx with backend A stopped | B and C answer | B 7, C 3 | [results](tests/local-results.txt) |
| Snapshots, retention, failed source | Old data kept, failure reported | As expected | [results](tests/local-results.txt) |

The rule simulation checks ordering logic only. It does not model NAT, proxy or connection state.

## Screenshots and Demo
The pfSense hostname and device ID are masked.

**VMware host-only networks**

![VMware virtual network editor](assets/screenshots/01-vmware-networks.png)

**pfSense interface assignment**

![pfSense console showing four interfaces](assets/screenshots/03-pfsense-interfaces.png)

**LAN2 rules as built (the block rule sits below the web allows)**

![LAN2 firewall rules](assets/screenshots/06-rules-lan2-as-built.png)

**Weighted round-robin result**

The page text in this run says "High Capacity - 50%" on every server. That was a labelling mistake, fixed in `configs/apache/`.

![Ten requests answered by servers A, B and C](assets/screenshots/14-weighted-round-robin.png)

**Backup restore points**

![Backup directories on the admin client](assets/screenshots/16-backup-directories.png)

All other evidence is in [assets/screenshots](assets/screenshots/).

## Troubleshooting
| Symptom | Cause | Fix |
|---|---|---|
| Nginx returns 502 | SELinux blocks outbound connections | `setsebool -P httpd_can_network_connect 1` |
| Client cannot back up | No SSH allow rule to Server A | Add the ADMIN to SERVER_A rule above the blocks |

More in [docs/troubleshooting.md](docs/troubleshooting.md).

## Security and Ethics
This is an isolated lab for learning, on systems I control. Screenshots are masked, and no keys, passwords or `config.xml` are stored here. Do not expose this design to the internet without TLS, patching and a fresh review.

## Lessons Learned
- **Rule order decides the policy.** pfSense stops at the first match, so a block below a broad allow does not protect that traffic.
- **"Any" includes private networks.** An internet rule needs private destinations blocked above it.
- **A successful test is not a secure result.** The load balancing worked while the client could also reach the zone it was meant to be blocked from.
- **Limits:** one firewall and one load balancer are single points of failure; traffic is plain HTTP; HTTPS is not filtered; the backup covers Server A only.

## Roadmap
- [ ] Apply the hardened rules in the lab and capture new evidence
- [ ] Apply the server, SSH and backup configurations and test a restore
- [ ] Record a SquidGuard block test and a longer limiter measurement
- [ ] Add TLS on the load balancer
- [ ] Add a second load balancer with a shared virtual IP
- [ ] Forward firewall and server logs to a SIEM

## References
- [pfSense documentation](https://docs.netgate.com/pfsense/en/latest/)
- [Nginx upstream module](https://nginx.org/en/docs/http/ngx_http_upstream_module.html)
- [rsync manual](https://download.samba.org/pub/rsync/rsync.1)
- [MITRE ATT&CK mitigations](https://attack.mitre.org/mitigations/enterprise/)

## Author
**Janiru Sudasinghe**: [GitHub](https://github.com/Janiru-Sudasinghe) · [LinkedIn](https://www.linkedin.com/in/janiru-sudasinghe/)

## License
Released under the [MIT License](LICENSE).
