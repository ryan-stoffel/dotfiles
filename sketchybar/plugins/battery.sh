#!/bin/sh
batt=$(pmset -g batt)
pct=$(echo "$batt" | grep -Eo '[0-9]+%' | head -1 | tr -d %)
[ -z "$pct" ] && exec sketchybar --set "$NAME" drawing=off

case $pct in
  100|9[0-9]) icon=󰁹 ;; 8[0-9]) icon=󰂂 ;; 7[0-9]) icon=󰂁 ;; 6[0-9]) icon=󰂀 ;;
  5[0-9]) icon=󰁿 ;; 4[0-9]) icon=󰁾 ;; 3[0-9]) icon=󰁽 ;; 2[0-9]) icon=󰁼 ;; *) icon=󰁺 ;;
esac
echo "$batt" | grep -q 'AC Power' && icon=󰂄

sketchybar --set "$NAME" icon="$icon" label="$pct%"
