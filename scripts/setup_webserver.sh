#!/usr/bin/env bash
# Run as root on a web server, from the repository root: scripts/setup_webserver.sh a|b|c
set -euo pipefail
node=${1:?usage: setup_webserver.sh a|b|c}
page="configs/apache/index-server-${node}.html"
[[ -f $page ]] || { echo "unknown node: $node" >&2; exit 1; }

dnf install -y httpd rsync
install -m 0644 "$page" /var/www/html/index.html
install -m 0644 configs/apache/hardening.conf /etc/httpd/conf.d/hardening.conf

# Only the load balancer may reach port 80
firewall-cmd --permanent --remove-service=http || true
firewall-cmd --permanent --add-rich-rule='rule family="ipv4" source address="10.0.0.10" service name="http" accept'
firewall-cmd --reload

apachectl configtest
systemctl enable httpd
systemctl restart httpd
