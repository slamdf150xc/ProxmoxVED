#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# Author: Randy (slamdf150xc)
# License: MIT | https://github.com/community-scripts/ProxmoxVED/raw/main/LICENSE
# Source: https://github.com/itsANHonor/Cinefile

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Installing Dependencies"
$STD apt install -y \
  build-essential \
  python3
msg_ok "Installed Dependencies"

NODE_VERSION="22" setup_nodejs

GH_INCLUDE_PRERELEASE=1 fetch_and_deploy_gh_release "cinefile" "itsANHonor/Cinefile" "tarball"

msg_info "Building Cinefile"
cd /opt/cinefile/client
$STD npm ci
$STD npm run build
rm -rf /opt/cinefile/client/node_modules

cd /opt/cinefile/server
$STD npm ci
$STD npm run build
$STD npm prune --omit=dev
cp -r /opt/cinefile/client/dist /opt/cinefile/server/public
msg_ok "Built Cinefile"

msg_info "Configuring Cinefile"
mkdir -p /opt/cinefile/data/uploads
var_admin_password="${var_admin_password:-$(openssl rand -hex 12)}"
var_tmdb_api_key="${var_tmdb_api_key:-}"
SESSION_SECRET=$(openssl rand -hex 32)
cat <<EOF >/opt/cinefile/.env
NODE_ENV=production
DATABASE_PATH=/opt/cinefile/data/database.sqlite
UPLOAD_DIR=/opt/cinefile/data/uploads
ADMIN_PASSWORD=${var_admin_password}
SESSION_SECRET=${SESSION_SECRET}
TMDB_API_KEY=${var_tmdb_api_key}
# MCP_API_KEY=
EOF
chmod 600 /opt/cinefile/.env
cd /opt/cinefile/server
$STD node -e "require('dotenv').config({ path: '/opt/cinefile/.env' }); require('./dist/database').setupDatabase().then(() => process.exit(0))"
msg_ok "Configured Cinefile"

msg_info "Creating Services"
cat <<EOF >/etc/systemd/system/cinefile.service
[Unit]
Description=Cinefile Admin Server (Full API)
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/cinefile/server
EnvironmentFile=/opt/cinefile/.env
Environment=PORT=3001
ExecStart=/usr/bin/node /opt/cinefile/server/dist/index-full.js
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

cat <<EOF >/etc/systemd/system/cinefile-readonly.service
[Unit]
Description=Cinefile Public Server (Read-Only)
After=network.target cinefile.service

[Service]
Type=simple
User=root
WorkingDirectory=/opt/cinefile/server
EnvironmentFile=/opt/cinefile/.env
Environment=PORT=3000
ExecStart=/usr/bin/node /opt/cinefile/server/dist/index-readonly.js
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
systemctl enable -q --now cinefile cinefile-readonly
msg_ok "Created Services"

motd_ssh
customize
cleanup_lxc
