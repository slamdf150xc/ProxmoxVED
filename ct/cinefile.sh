#!/usr/bin/env bash
# Engine comes from community-scripts/core; this repo only ships the scripts.
# A local core checkout wins (COMMUNITY_SCRIPTS_CORE_DIR, else a sibling ../core),
# so a fork or branch of core can be tested without editing this file.
_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")
# Copyright (c) 2021-2026 community-scripts ORG
# Author: Randy (slamdf150xc)
# License: MIT | https://github.com/community-scripts/ProxmoxVED/raw/main/LICENSE
# Source: https://github.com/itsANHonor/Cinefile

APP="Cinefile"
var_tags="${var_tags:-media;catalog;movies}"
var_cpu="${var_cpu:-2}"
var_ram="${var_ram:-2048}"
var_disk="${var_disk:-8}"
var_os="${var_os:-debian}"
var_version="${var_version:-13}"
#var_arm64="${var_arm64:-no}" # unset = ask the user; set yes/no only when verified
var_unprivileged="${var_unprivileged:-1}"

export var_admin_password="${var_admin_password:-}"
export var_tmdb_api_key="${var_tmdb_api_key:-}"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ ! -d /opt/cinefile ]]; then
    msg_error "No ${APP} Installation Found!"
    exit
  fi

  if check_for_gh_release "cinefile" "itsANHonor/Cinefile" "v2.1.0-rc.3" "Pinned to v2.1.0-rc.3 for barcode scanning"; then
    msg_info "Stopping Services"
    systemctl stop cinefile cinefile-readonly
    msg_ok "Stopped Services"

    create_backup /opt/cinefile/.env /opt/cinefile/data

    CLEAN_INSTALL=1 fetch_and_deploy_gh_release "cinefile" "itsANHonor/Cinefile" "tarball" "v2.1.0-rc.3"

    restore_backup

    msg_info "Building Cinefile"
    cd /opt/cinefile/client
    $STD npm ci
    $STD npm run build
    rm -rf /opt/cinefile/client/node_modules

    cd /opt/cinefile/server
    $STD npm ci
    $STD npm run build
    $STD npm prune --omit=dev
    rm -rf /opt/cinefile/server/public
    cp -r /opt/cinefile/client/dist /opt/cinefile/server/public
    $STD node -e "require('dotenv').config({ path: '/opt/cinefile/.env' }); require('./dist/database').setupDatabase().then(() => process.exit(0))"
    msg_ok "Built Cinefile"

    msg_info "Starting Services"
    systemctl start cinefile cinefile-readonly
    msg_ok "Started Services"
    msg_ok "Updated successfully!"
  fi
  exit
}

start
build_container
description

msg_ok "Completed Successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Access it using the following URLs:${CL}"
echo -e "${GATEWAY}${BGN}http://${IP}:3000${CL} (Public Read-Only)"
echo -e "${GATEWAY}${BGN}http://${IP}:3001${CL} (Admin Panel)"
echo -e "${INFO}${YW}Admin password and configuration are stored in /opt/cinefile/.env${CL}"
