#!/bin/bash
# Fast keyboard, instant Dock, detailed Finder. Maintained by Claude; ask Claude to change it.
#
#   macos.sh          apply settings (only touches what has drifted)
#   macos.sh check    report current state, exit 1 if anything has drifted
#   macos.sh install  apply, and re-apply at every login via a LaunchAgent
#   macos.sh undo     return to macOS defaults and remove the LaunchAgent
#
# Must work with the stock /bin/bash (3.2).
set -euo pipefail

# --- Tunables: 1 tick = 15 ms ------------------------------------------------
KEY_REPEAT=1           # time between repeats while holding a key (15 ms)
INITIAL_KEY_REPEAT=12  # hold time before repeating (180 ms); raise if letters double

# domain | key | type | value
SETTINGS="
NSGlobalDomain|KeyRepeat|int|$KEY_REPEAT
NSGlobalDomain|InitialKeyRepeat|int|$INITIAL_KEY_REPEAT
NSGlobalDomain|ApplePressAndHoldEnabled|bool|0
com.apple.dock|autohide|bool|1
com.apple.dock|autohide-delay|float|0
com.apple.dock|autohide-time-modifier|float|0
NSGlobalDomain|AppleShowAllExtensions|bool|1
com.apple.finder|FXPreferredViewStyle|string|clmv
com.apple.finder|FXPreferredSearchViewStyle|string|clmv
com.apple.finder|ShowPathbar|bool|1
com.apple.finder|ShowStatusBar|bool|1
com.apple.finder|ShowPreviewPane|bool|1
com.apple.finder|_FXShowPosixPathInTitle|bool|1
com.apple.finder|_FXEnableColumnAutoSizing|bool|1
com.apple.finder|ShowRecentTags|bool|0
com.apple.finder|NewWindowTarget|string|PfHm
com.apple.finder|NewWindowTargetPath|string|file://$HOME/
"
# ApplePressAndHoldEnabled=0: holding a letter repeats it (no accent popup).
# clmv: column view. PfHm: new windows open the home folder.
# Downloads and /Applications ignore the default view; each was set to columns once
# in Finder, which saves that in a .DS_Store file (Downloads: the one in ~).
# The Finder sidebar and list/icon view details live in finder.js.

# Folders hidden in Finder (still there; Cmd+Shift+. shows them).
HIDDEN="
$HOME/Public
$HOME/Public/Drop Box
"

LABEL="local.dotfiles.macos"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
DIR="$(cd "$(dirname "$0")" && pwd)"
SELF="$DIR/$(basename "$0")"
TICK_NS=15000000

# Live keyboard state: succeeds if every device reporting property $1 has value $2.
hid_ok() {
  /usr/bin/hidutil property --get "$1" |
    awk -v want="$2" '$3 ~ /^[0-9]+$/ { n++; if ($3 != want) bad++ } END { exit !(n && !bad) }'
}

set_hid() {  # repeat ticks, initial ticks; takes effect without logging out
  /usr/bin/hidutil property --set \
    "{\"HIDKeyRepeat\":$(($1 * TICK_NS)),\"HIDInitialKeyRepeat\":$(($2 * TICK_NS))}" >/dev/null
}

live_ok() {
  hid_ok HIDKeyRepeat $((KEY_REPEAT * TICK_NS)) &&
    hid_ok HIDInitialKeyRepeat $((INITIAL_KEY_REPEAT * TICK_NS))
}

walk() {  # check|apply
  local drift=0 dock=0 finder=0 domain key type want have value out
  while IFS='|' read -r domain key type want; do
    [ -n "$domain" ] || continue
    have="$(/usr/bin/defaults read "$domain" "$key" 2>/dev/null || echo unset)"
    if [ "$have" = "$want" ]; then echo "ok     $key = $have"; continue; fi
    drift=1
    if [ "$1" = check ]; then echo "DRIFT  $key = $have (want $want)"; continue; fi
    # `defaults write -bool` accepts only words, but reads back as 0/1.
    case "$type$want" in bool1) value=true ;; bool0) value=false ;; *) value="$want" ;; esac
    /usr/bin/defaults write "$domain" "$key" "-$type" "$value"
    echo "set    $key: $have -> $want"
    case "$domain:$key" in
      com.apple.dock:*) dock=1 ;;
      com.apple.finder:*|*:AppleShowAllExtensions) finder=1 ;;
    esac
  done <<< "$SETTINGS"

  if live_ok; then
    echo "ok     live keyboard speed"
  elif [ "$1" = check ]; then
    echo "DRIFT  live keyboard speed"; drift=1
  else
    set_hid "$KEY_REPEAT" "$INITIAL_KEY_REPEAT"; echo "set    live keyboard speed"
  fi

  while IFS= read -r have; do
    [ -d "$have" ] || continue
    case ",$(/usr/bin/stat -f %Sf "$have")," in
      *,hidden,*) echo "ok     hidden: $have" ;;
      *) if [ "$1" = check ]; then echo "DRIFT  not hidden: $have"; drift=1
         else /usr/bin/chflags hidden "$have"; echo "set    hidden: $have"; fi ;;
    esac
  done <<< "$HIDDEN"

  if [ "$1" = apply ]; then mkdir -p "$HOME/Developer"; fi  # the sidebar links to it
  out="$(/usr/bin/osascript -l JavaScript "$DIR/finder.js" "$1")" || out="DRIFT  finder.js failed"
  printf '%s\n' "$out"
  case "$out" in *DRIFT*) drift=1 ;; esac
  case "$out" in *"set    "*) finder=1 ;; esac

  if [ "$finder" = 1 ]; then /usr/bin/killall Finder || true; fi  # relaunches itself
  if [ "$dock" = 1 ]; then /usr/bin/killall Dock || true; fi  # relaunches itself
  [ "$1" = apply ] || return "$drift"
}

unload_agent() { /bin/launchctl bootout "gui/$UID/$LABEL" 2>/dev/null || true; }

case "${1:-apply}" in
  apply) walk apply ;;
  check) walk check ;;
  install)
    walk apply
    mkdir -p "$(dirname "$PLIST")"
    cat > "$PLIST" <<XML
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array><string>/bin/bash</string><string>$SELF</string><string>apply</string></array>
  <key>RunAtLoad</key><true/>
</dict></plist>
XML
    /usr/bin/plutil -lint -s "$PLIST"
    unload_agent
    /bin/launchctl bootstrap "gui/$UID" "$PLIST"
    echo "installed $PLIST"
    ;;
  undo)
    unload_agent; rm -f "$PLIST"
    while IFS= read -r have; do
      if [ -d "$have" ]; then /usr/bin/chflags nohidden "$have"; fi
    done <<< "$HIDDEN"
    for k in KeyRepeat InitialKeyRepeat ApplePressAndHoldEnabled; do
      /usr/bin/defaults delete NSGlobalDomain "$k" 2>/dev/null || true
    done
    /usr/bin/defaults delete NSGlobalDomain AppleShowAllExtensions 2>/dev/null || true
    for k in FXPreferredViewStyle FXPreferredSearchViewStyle ShowPathbar ShowStatusBar ShowPreviewPane \
             _FXShowPosixPathInTitle _FXEnableColumnAutoSizing ShowRecentTags NewWindowTarget NewWindowTargetPath; do
      /usr/bin/defaults delete com.apple.finder "$k" 2>/dev/null || true
    done  # the sidebar and view details stay: change those in Finder's settings
    /usr/bin/killall Finder || true
    for k in autohide-delay autohide-time-modifier; do  # auto-hide itself stays on
      /usr/bin/defaults delete com.apple.dock "$k" 2>/dev/null || true
    done
    /usr/bin/hidutil property --set '{"HIDKeyRepeat":83333333,"HIDInitialKeyRepeat":500000000}' >/dev/null
    /usr/bin/killall Dock || true
    ;;
  *) sed -n '2,8p' "$0"; exit 2 ;;
esac
