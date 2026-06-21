#!/usr/bin/env bash
set -euo pipefail

APP_NAME="type-review"
REPO_URL="${REPO_URL:-https://github.com/xiaolai/type-review.git}"
BRANCH="${BRANCH:-main}"
APP_DIR="${APP_DIR:-/opt/${APP_NAME}}"
WEB_ROOT="${WEB_ROOT:-/var/www/${APP_NAME}}"
NGINX_CONF="/etc/nginx/sites-available/${APP_NAME}"
NGINX_LINK="/etc/nginx/sites-enabled/${APP_NAME}"
PORT="${PORT:-8080}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Please run as root:"
  echo "  sudo PORT=${PORT} bash $0"
  exit 1
fi

echo "==> Installing system dependencies"
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl git nginx rsync ufw

need_node=0
if ! command -v node >/dev/null 2>&1; then
  need_node=1
else
  node_major="$(node -v | sed 's/^v//' | cut -d. -f1)"
  if [[ "${node_major}" -lt 20 ]]; then
    need_node=1
  fi
fi

if [[ "${need_node}" -eq 1 ]]; then
  echo "==> Installing Node.js 22"
  curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
  apt-get install -y nodejs
fi

echo "==> Installing pnpm"
npm install -g pnpm@latest

echo "==> Fetching source into ${APP_DIR}"
if [[ -d "${APP_DIR}/.git" ]]; then
  git -C "${APP_DIR}" fetch --depth 1 origin "${BRANCH}"
  git -C "${APP_DIR}" reset --hard "origin/${BRANCH}"
else
  git clone --depth 1 --branch "${BRANCH}" "${REPO_URL}" "${APP_DIR}"
fi

echo "==> Installing JavaScript dependencies"
cd "${APP_DIR}"
pnpm install --frozen-lockfile --ignore-scripts

echo "==> Building production static files"
pnpm build

echo "==> Publishing dist to ${WEB_ROOT}"
mkdir -p "${WEB_ROOT}"
rsync -a --delete "${APP_DIR}/dist/" "${WEB_ROOT}/"
chown -R www-data:www-data "${WEB_ROOT}"

echo "==> Writing Nginx site config on port ${PORT}"
cat > "${NGINX_CONF}" <<EOF
server {
    listen ${PORT};
    listen [::]:${PORT};
    server_name _;

    root ${WEB_ROOT};
    index index.html;

    add_header Content-Security-Policy "default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'self'; base-uri 'self'; form-action 'none'; frame-ancestors 'none'; object-src 'none'" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header Referrer-Policy "no-referrer" always;
    add_header Permissions-Policy "camera=(), microphone=(), geolocation=(), payment=(), usb=()" always;
    add_header Cross-Origin-Opener-Policy "same-origin" always;
    add_header X-Frame-Options "DENY" always;

    location / {
        try_files \$uri \$uri/ /index.html;
    }
}
EOF

ln -sf "${NGINX_CONF}" "${NGINX_LINK}"
rm -f /etc/nginx/sites-enabled/default

echo "==> Enabling and starting Nginx as a background system service"
nginx -t
systemctl enable nginx
systemctl restart nginx

echo "==> Checking local firewall"
if ufw status | grep -q "Status: active"; then
  ufw allow "${PORT}/tcp"
  echo "UFW is active; allowed ${PORT}/tcp"
else
  echo "UFW is inactive; no local firewall rule was needed."
fi

public_ip="$(curl -fsS --max-time 5 https://api.ipify.org || true)"

echo
echo "Deployment complete."
echo "Nginx is running in the background via systemd, so it will keep serving after this terminal exits."
echo "It is also enabled to start automatically after reboot."
echo
echo "Service status:"
systemctl --no-pager --lines=0 status nginx || true
echo
echo "Local URL:  http://127.0.0.1:${PORT}"
if [[ -n "${public_ip}" ]]; then
  echo "Public URL: http://${public_ip}:${PORT}"
fi
echo
echo "If the public URL does not open, check your cloud provider security group for TCP port ${PORT}."
