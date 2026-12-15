#!/bin/sh
# Connected or not. Reading the network name needs Location Services, so it is skipped.
if ipconfig getifaddr en0 >/dev/null; then icon=󰖩; else icon=󰖪; fi
sketchybar --set "$NAME" icon="$icon"
