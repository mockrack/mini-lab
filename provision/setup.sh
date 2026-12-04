#!/usr/bin/env bash
# Prepares a fresh Rocky Linux / AlmaLinux 10 machine as the practice server.
# Run once as root. Safe to re-run.
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run this as root." >&2
  exit 1
fi

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Installing packages the tasks rely on"
dnf -y -q install httpd firewalld lvm2 xfsprogs sudo cronie curl \
  policycoreutils-python-utils >/dev/null

echo "==> Baseline state"
systemctl enable --now firewalld >/dev/null 2>&1
systemctl enable --now crond >/dev/null 2>&1
# The web server is installed but deliberately left stopped and disabled.
systemctl disable --now httpd >/dev/null 2>&1 || true
echo "practice-lab web page" > /var/www/html/index.html
restorecon -q /var/www/html/index.html

# SELinux must be enforcing for the tasks to mean anything.
if [[ "$(getenforce)" != "Enforcing" ]]; then
  sed -i 's/^SELINUX=.*/SELINUX=enforcing/' /etc/selinux/config
  setenforce 1 || echo "    SELinux will be enforcing after a reboot."
fi

echo "==> Accounts and files used by the tasks"
cat > /usr/local/bin/labreport <<'EOF'
#!/usr/bin/env bash
date +"%F %T report run" >> /var/tmp/labreport.log
EOF
chmod 755 /usr/local/bin/labreport

echo "==> A service with a fault for the troubleshooting task"
cat > /usr/local/bin/labapp <<'EOF'
#!/usr/bin/env bash
while true; do sleep 30; done
EOF
chmod 755 /usr/local/bin/labapp
restorecon -q /usr/local/bin/labapp /usr/local/bin/labreport

if [[ ! -f /etc/systemd/system/labapp.service ]]; then
  cat > /etc/systemd/system/labapp.service <<'EOF'
[Unit]
Description=Practice lab application
After=network.target

[Service]
ExecStart=/usr/local/bin/labapp-server
Restart=no

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  # Try to start it once so the failure is visible in its status and journal.
  systemctl start labapp.service >/dev/null 2>&1 || true
fi

echo "==> Installing the checker"
# /usr/bin, not /usr/local/bin: sudo's default path on this OS family leaves /usr/local out.
install -m 755 "$HERE/../check.sh" /usr/bin/labcheck

echo
echo "Practice server ready. Read tasks.md, do the work, reboot, then run: sudo labcheck"
