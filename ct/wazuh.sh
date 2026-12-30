#!/usr/bin/env bash
# Engine comes from community-scripts/core; this repo only ships the scripts.
# A local core checkout wins (COMMUNITY_SCRIPTS_CORE_DIR, else a sibling ../core),
# so a fork or branch of core can be tested without editing this file.
_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")
# Copyright (c) 2021-2026 community-scripts ORG
# Author: Omar Minaya | Co-Author: Randy (slamdf150xc)
# License: MIT | https://github.com/community-scripts/ProxmoxVED/raw/main/LICENSE
# Source: https://wazuh.com/

APP="Wazuh"
var_tags="${var_tags:-security;monitoring;siem}"
var_cpu="${var_cpu:-4}"
var_ram="${var_ram:-8192}"
var_disk="${var_disk:-50}"
var_os="${var_os:-ubuntu}"
var_version="${var_version:-24.04}"
#var_arm64="${var_arm64:-no}" # unset = ask the user; set yes/no only when verified
var_unprivileged="${var_unprivileged:-1}"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ -d /var/ossec && ! -d /var/wazuh-manager ]]; then
    msg_error "Wazuh 4.x installation detected. In-place upgrade to Wazuh 5.0 is not supported."
    msg_info "Deploy a fresh Wazuh 5.0 container and migrate using wazuh-migrate.sh."
    exit 1
  fi

  if [[ ! -d /var/wazuh-manager ]]; then
    msg_error "No ${APP} Installation Found!"
    exit
  fi

  if [[ ! -f /etc/apt/sources.list.d/wazuh.sources && ! -f /etc/apt/sources.list.d/wazuh.list ]]; then
    setup_deb822_repo \
      "wazuh" \
      "https://packages.wazuh.com/key/GPG-KEY-WAZUH" \
      "https://packages.wazuh.com/production/5.x/apt" \
      "stable" \
      "main"
  fi

  msg_info "Updating Wazuh LXC"
  apt_update_safe
  $STD apt upgrade -y
  msg_ok "Updated Wazuh LXC"
  msg_ok "Updated successfully!"
  exit
}

start
build_container
description

msg_ok "Completed Successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Access it using the following URL:${CL}"
echo -e "${GATEWAY}${BGN}https://${IP}:443${CL}"
echo -e "${INFO}${YW}Default username: admin (password stored in /etc/wazuh-indexer/export/credentials.env)${CL}"
echo -e "${INFO}${YW}Read password: grep '^WAZUH_INDEXER_ADMIN_PASSWORD=' /etc/wazuh-indexer/export/credentials.env | cut -d= -f2-${CL}"
