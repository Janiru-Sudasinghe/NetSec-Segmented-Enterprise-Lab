#!/usr/bin/env bash
# Run as root on 10.0.0.10 from the repository root.
set -euo pipefail
dnf install -y nginx
cp -a /etc/nginx/nginx.conf "/etc/nginx/nginx.conf.bak.$(date +%s)"
install -m 0644 configs/nginx/nginx.conf /etc/nginx/nginx.conf
setsebool -P httpd_can_network_connect 1   # SELinux: allow Nginx to reach the backends
nginx -t
firewall-cmd --permanent --add-service=http
firewall-cmd --reload
systemctl enable nginx
systemctl restart nginx
