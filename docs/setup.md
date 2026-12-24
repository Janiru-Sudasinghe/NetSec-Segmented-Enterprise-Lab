# Setup

These steps build the hardened design. They have not been run end to end on the VM lab, so take a VM snapshot first.

## 1. Networks
In the VMware Virtual Network Editor create host-only networks 10.0.0.0/24, 192.168.3.0/24 and 172.16.0.0/24 with DHCP off. Give pfSense one adapter on each, plus one on NAT. Give every other VM a static address, with its zone's pfSense address as gateway and DNS server.

## 2. pfSense
Set the interface addresses, install the squid, squidGuard and Lightsquid packages, then follow [the pfSense settings](../configs/pfsense/settings.md).
Check: the admin client opens the GUI and another zone cannot.

## 3. Web servers
Copy this repository to each server (a VMware shared folder or ISO works), then as root run `scripts/setup_webserver.sh a`, `b` or `c`.
Check on the load balancer: `curl http://10.0.0.6`.

## 4. Load balancer
Run `scripts/setup_loadbalancer.sh`.
Check: `curl http://10.0.0.10/lb-health` returns `ok`.

## 5. Backup
On the admin client, as root:

```bash
dnf install -y rsync openssh-clients cronie
ssh-keygen -t ed25519 -f /root/.ssh/backup_ed25519 -N ''
install -m 0750 scripts/backup.sh /usr/local/sbin/backup.sh
install -m 0644 configs/backup/enterprise-backup.cron /etc/cron.d/enterprise-backup
install -m 0644 configs/backup/logrotate.conf /etc/logrotate.d/enterprise-backup
```

The key has no passphrase so that cron can use it. Server A limits what the key can do.

On Server A, as root:

```bash
id backup >/dev/null 2>&1 || useradd -m backup
usermod -s /bin/bash backup
dnf provides '*/rrsync'    # install the package it names
setfacl -R -m u:backup:rX /data
setfacl -R -d -m u:backup:rX /data
home=$(getent passwd backup | cut -d: -f6)
install -d -m 700 -o backup -g backup "$home" "$home/.ssh"
```

Put the line from [authorized_keys.example](../configs/ssh/authorized_keys.example), with your public key, in `$home/.ssh/authorized_keys` (mode 600, owned by `backup`). If `rrsync` is installed somewhere other than `/usr/bin`, change the path in that line.

From the admin client run `ssh-keyscan 10.0.0.6 >> /root/.ssh/known_hosts` and compare the fingerprint with the one on Server A's console.
Check: `/usr/local/sbin/backup.sh` ends with `OK snapshot`.

## 6. SSH hardening
Only after key login works, and with a console session open, create a key-based admin account on each SSH server. Then copy `configs/ssh/10-hardening.conf` to `/etc/ssh/sshd_config.d/`, run `sshd -t` and `systemctl reload sshd`. Allow port 22 in firewalld only from 192.168.3.6.

## 7. Restore

```bash
ls /var/backups/enterprise-lab
rsync -a /var/backups/enterprise-lab/latest/ /tmp/restore-check/
```
