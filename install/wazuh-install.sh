#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# Author: Omar Minaya | Co-Author: Randy (slamdf150xc)
# License: MIT | https://github.com/community-scripts/ProxmoxVED/raw/main/LICENSE
# Source: https://wazuh.com/

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

RELEASE=$(get_latest_gh_tag "wazuh/wazuh" "v5." | sed "s/^v//")

confirm_external_installer "https://wazuh.com/" "https://packages.wazuh.com/production/5.x/installation-assistant/wazuh-install-${RELEASE}.sh"

msg_info "Setting up Wazuh ${RELEASE} (All-in-One)"
WORKDIR=$(mktemp -d)
curl -fsSL "https://packages.wazuh.com/production/5.x/installation-assistant/wazuh-install-${RELEASE}.sh" -o "${WORKDIR}/wazuh-install-${RELEASE}.sh"
chmod +x "${WORKDIR}/wazuh-install-${RELEASE}.sh"
if [[ "$STD" == "silent" ]]; then
  bash "${WORKDIR}/wazuh-install-${RELEASE}.sh" -a -id >/dev/null 2>&1 || {
    tail -n 30 /var/log/wazuh-install.log 2>/dev/null || true
    rm -rf "${WORKDIR}"
    msg_error "The Wazuh 5.x installer failed; check /var/log/wazuh-install.log for details"
    exit 1
  }
else
  bash "${WORKDIR}/wazuh-install-${RELEASE}.sh" -a -id
fi
rm -rf "${WORKDIR}"
msg_ok "Set up Wazuh ${RELEASE}"

setup_deb822_repo \
  "wazuh" \
  "https://packages.wazuh.com/key/GPG-KEY-WAZUH" \
  "https://packages.wazuh.com/production/5.x/apt" \
  "stable" \
  "main"

if [[ -d /dev/.lxc ]] && grep -q '</rootcheck>' /etc/wazuh-manager/wazuh-manager.conf 2>/dev/null; then
  msg_info "Adding LXC rootcheck exclusion"
  sed -i '/<\/rootcheck>/i \    <ignore>/dev/.lxc</ignore>' /etc/wazuh-manager/wazuh-manager.conf
  msg_ok "Added LXC rootcheck exclusion"
fi

motd_ssh
customize
cleanup_lxc
