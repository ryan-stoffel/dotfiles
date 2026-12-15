#!/bin/sh
# Omarchy-style (Hyprland dwindle) splits. AeroSpace runs this for every new tiled window.
# A new window lands beside the focused one. From the third tiled window on, join it with
# that neighbor so it splits the neighbor in half instead of adding a narrower column.
aerospace=/opt/homebrew/bin/aerospace
tiled=$($aerospace list-windows --workspace focused --format '%{window-layout}' | grep -cv floating)
[ "$tiled" -ge 3 ] || exit 0
case $($aerospace list-windows --focused --format '%{window-parent-container-layout}') in
  v_*) exec $aerospace join-with up ;;
  *) exec $aerospace join-with left ;;
esac
