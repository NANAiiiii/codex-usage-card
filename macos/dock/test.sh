#!/bin/bash
# Run mode transitions in a temporary home without touching Dock or launchd.
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
cp dock.sh "$tmp/"
cd "$tmp"
export HOME="$tmp/home"
export PATH="$tmp/bin:$PATH"
mkdir -p bin "build/Codex 增强.app"
cat > build.sh <<'SH'
exit 0
SH
cat > build/DockSlot <<'SH'
#!/bin/bash
echo "$1" >> "$HOME/events"
if [[ $1 == save ]]; then touch build/original.plist; fi
SH
cat > bin/launchctl <<'SH'
#!/bin/bash
case "$1" in
  bootstrap) plutil -lint "$3" && test -z "${FAIL_BOOT:-}" && touch "$HOME/loaded";;
  print) test -f "$HOME/loaded";;
  bootout) mv "$HOME/loaded" "$HOME/stopped";;
  *) exit 1;;
esac
SH
chmod +x build/DockSlot bin/launchctl
mkdir "$HOME"
bash dock.sh install
test -d "$HOME/Applications/Codex 增强.app"
if bash dock.sh install; then exit 1; fi
test ! -e "$HOME/loaded"
if FAIL_BOOT=1 bash dock.sh single; then exit 1; fi
bash dock.sh single
test -f "$HOME/loaded"
bash dock.sh dual
test ! -e "$HOME/loaded"
bash dock.sh single
bash dock.sh remove
test ! -e "$HOME/loaded"
test ! -e "$HOME/Applications/Codex 增强.app"
test "$(xargs < "$HOME/events")" = "save dual dual dual remove"
echo 'Dock mode transition tests passed'
