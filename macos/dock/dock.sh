#!/bin/bash
set -eu
cd "$(dirname "$0")"
[[ $(uname -s) == Darwin ]] || { echo '仅支持 macOS' >&2; exit 1; }
umask 077
dir="$HOME/Library/Application Support/CodexUsageCardDock"
app="$HOME/Applications/Codex 增强.app"
label=local.codex.companion.dockslot
job="$HOME/Library/LaunchAgents/$label.plist"
domain="gui/$(id -u)"
mode=${1:-install}

if [[ "$mode" == install ]]; then
  if [[ -e "$app" || -e "$dir" || -e "$job" ]]; then
    echo '已有启动器或 Dock 配置，未覆盖。' >&2
    exit 1
  fi
  bash build.sh
  build/DockSlot save
  mkdir -p "$HOME/Applications" "$dir"
  install -m 700 build/DockSlot "$dir/DockSlot"
  install -m 600 build/original.plist "$dir/original.plist"
  ditto "build/Codex 增强.app" "$app"
  "$dir/DockSlot" dual
  exit 0
fi

[[ -x "$dir/DockSlot" && -f "$dir/original.plist" ]] || { echo '请先安装此版本。' >&2; exit 1; }
case "$mode" in
  single)
    [[ -d "$app" && ! -e "$job" ]] || { echo '请检查启动器是否存在、单图标是否已启用。' >&2; exit 1; }
    mkdir -p "$HOME/Library/LaunchAgents"
    python3 - "$label" "$dir" "$job" <<'PY'
import plistlib, sys
label, directory, job = sys.argv[1:]
with open(job, 'xb') as f:
    plistlib.dump(dict(Label=label, ProgramArguments=[directory+'/DockSlot','watch'],
                      RunAtLoad=True, KeepAlive=dict(SuccessfulExit=False), ThrottleInterval=15), f)
PY
    if ! launchctl bootstrap "$domain" "$job"; then
      mv "$job" "$dir/disabled.plist"
      "$dir/DockSlot" dual
      exit 1
    fi
    ;;
  dual|remove)
    if launchctl print "$domain/$label" >/dev/null 2>&1; then
      launchctl bootout "$domain/$label"
    fi
    if [[ -f "$job" ]]; then mv "$job" "$dir/disabled.plist"; fi
    "$dir/DockSlot" "$mode"
    if [[ "$mode" == remove ]]; then
      backup=$(mktemp -d "$HOME/Library/Application Support/CodexUsageCardDock-backup.XXXXXX")
      if [[ -d "$app" ]]; then mv "$app" "$backup/"; fi
      mv "$dir" "$backup/"
      echo "已移除增强入口，备份位于 $backup"
    fi
    ;;
  *) echo '用法: bash dock.sh install|single|dual|remove' >&2; exit 2;;
esac
