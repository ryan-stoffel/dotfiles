#!/bin/bash
# Moves folders that apps drop into ~ into ~/Developer/scratch; empty ones are removed.
# Hides entries that must stay in ~ but never need opening from Finder.
# Unmounts OrbStack's ~/OrbStack file share, which Docker does not need.
set -u
scratch="$HOME/Developer/scratch"

relocate() {
  local src="$1" dest="$2"
  [ -d "$src" ] && [ ! -L "$src" ] || return 0
  rm -f "$src/.DS_Store"
  if rmdir "$src" 2>/dev/null; then
    return 0
  fi
  mkdir -p "$dest"
  mv "$src" "$dest/$(basename "$src")-$(date +%Y%m%d-%H%M%S)"
}

relocate "$HOME/Claude outputs" "$scratch/claude"

# Runs on every mount (StartOnMount). OrbStack remounts the share each time it starts.
if /sbin/mount | /usr/bin/grep -q " on $HOME/OrbStack "; then
  /sbin/umount "$HOME/OrbStack"
fi

# skills-lock.json is the skills CLI lock for ~/.agents/skills. Rewrites drop the flag, so re-apply on every run.
for entry in Applications OrbStack Public skills-lock.json; do
  [ -e "$HOME/$entry" ] && chflags hidden "$HOME/$entry"
done
