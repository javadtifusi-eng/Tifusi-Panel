# Installs the `tifusi-panel` / `tifusi-node` commands and the shared `tifusi`
# launcher (scripts/tifusi). Sourced by install.sh and manage.sh from the
# install directory, and by install-node.sh from its clone.

# Copy then rename, so a tifusi-panel that is currently running is never overwritten mid-read.
place_command() {
  cp "$1" "$2.tmp.$$" && chmod 755 "$2.tmp.$$" && mv -f "$2.tmp.$$" "$2"
}

install_panel_commands() {
  local bin=/usr/local/bin
  # Before the launcher, Tifusi Bot kept its menu at `tifusi`; move it so `tifusi bot` still finds it.
  if [ -f "$bin/tifusi" ] && [ ! -e "$bin/tifusi-bot" ] && grep -q "Tifusi Bot — One-Line Installer" "$bin/tifusi"; then
    mv "$bin/tifusi" "$bin/tifusi-bot"
  fi
  place_command manage.sh "$bin/tifusi-panel"
  place_command scripts/tifusi "$bin/tifusi"
  install_update_trigger
}

# Settings > Panel update: the panel can't replace its own containers, so it
# only drops data/panel-update/request; this path unit sees it and runs
# `tifusi-panel update-from-panel` on the host. The panel never gets Docker or
# a shell; the only thing it can ask for is the same update the menu runs.
install_update_trigger() {
  command -v systemctl >/dev/null 2>&1 || return 0
  [ -d /run/systemd/system ] || return 0
  local dir
  dir="$(pwd)/data/panel-update"
  mkdir -p "$dir" || return 0
  cat > /etc/systemd/system/tifusi-panel-update.path <<UNIT
[Unit]
Description=Tifusi Panel: run an update the panel asked for

[Path]
PathExists=$dir/request
Unit=tifusi-panel-update.service

[Install]
WantedBy=multi-user.target
UNIT
  cat > /etc/systemd/system/tifusi-panel-update.service <<UNIT
[Unit]
Description=Tifusi Panel update requested from the panel

[Service]
Type=oneshot
ExecStart=/usr/local/bin/tifusi-panel update-from-panel
TimeoutStartSec=1800
UNIT
  if systemctl daemon-reload >/dev/null 2>&1 && systemctl enable --now tifusi-panel-update.path >/dev/null 2>&1; then
    echo 1 > "$dir/ready"
  fi
}

# A node server has no install directory of its own, so this takes the path to
# a checkout (install-node.sh's clone) rather than running from one.
install_node_commands() {
  local src=$1 bin=/usr/local/bin
  place_command "$src/scripts/manage-node.sh" "$bin/tifusi-node"
  place_command "$src/scripts/tifusi" "$bin/tifusi"
}
