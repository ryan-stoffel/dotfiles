#!/bin/sh
# Left click opens Sound settings, right click toggles mute, scrolling changes the volume.
# volume_change passes the new level in $INFO.
case $SENDER in
  mouse.clicked)
    if [ "$BUTTON" = right ]; then
      osascript -e 'set volume output muted (not (output muted of (get volume settings)))'
    else
      open x-apple.systempreferences:com.apple.Sound-Settings.extension
    fi
    exit 0 ;;
  mouse.scrolled)
    osascript -e "set volume output volume (output volume of (get volume settings)) + $SCROLL_DELTA * 2"
    exit 0 ;;
esac

vol=${INFO:-$(osascript -e 'output volume of (get volume settings)')}
[ "$(osascript -e 'output muted of (get volume settings)')" = true ] && vol=0
case $vol in
  0) icon=󰝟 ;; [0-9]|[1-2][0-9]) icon=󰕿 ;; [3-6][0-9]) icon=󰖀 ;; *) icon=󰕾 ;;
esac
sketchybar --set "$NAME" icon="$icon"
