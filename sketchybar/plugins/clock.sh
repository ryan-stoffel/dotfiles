#!/bin/sh
# Omarchy's clock format: "Tue Dec 15  8:47 AM".
sketchybar --set "$NAME" label="$(date '+%a %b %-d  %-I:%M %p')"
