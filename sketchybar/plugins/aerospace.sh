#!/bin/bash
# Workspaces 1-5 always show, like Omarchy. 6-10 show only when they hold windows.
# Focused is white, occupied is dimmed, empty is dimmer.
aerospace=/opt/homebrew/bin/aerospace
focused=${FOCUSED_WORKSPACE:-$($aerospace list-workspaces --focused)}
occupied=" $($aerospace list-workspaces --monitor all --empty no | tr '\n' ' ') "

args=()
for sid in 1 2 3 4 5 6 7 8 9 10; do
  if [ "$sid" = "$focused" ]; then color=0xffffffff draw=on
  elif [[ $occupied == *" $sid "* ]]; then color=0x99ffffff draw=on
  elif [ "$sid" -le 5 ]; then color=0x40ffffff draw=on
  else draw=off
  fi
  args+=(--set "space.$sid" label.color=$color drawing=$draw)
done
sketchybar "${args[@]}"
