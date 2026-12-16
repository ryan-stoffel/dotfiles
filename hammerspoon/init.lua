-- Hammerspoon: https://www.hammerspoon.org/docs/
-- Loaded from ~/.dotfiles via MJConfigFile (nix-darwin/modules/darwin/sketchybar.nix).
-- Reload after editing: hs -c 'hs.reload()' or the Hammerspoon console.

require("hs.ipc") -- enables the `hs` CLI
hs.autoLaunch(true)
hs.menuIcon(false)
hs.dockIcon(false)

-- The macOS menu bar is hidden behind SketchyBar and slides in whenever the pointer
-- touches the top edge of a screen. Stop the pointer EDGE points short of that edge.
-- Hold Option while moving up to reach the real menu bar.
local EDGE = 6 -- macOS reveals the bar at 4pt or less on macOS 27
local types = hs.eventtap.event.types

-- Global so it isn't garbage-collected.
menubarGuard = hs.eventtap.new({ types.mouseMoved, types.leftMouseDragged }, function(event)
  if event:getFlags().alt then return false end
  local point = event:location()
  local screen = hs.mouse.getCurrentScreen()
  if not screen then return false end
  local top = screen:fullFrame().y
  if point.y < top + EDGE then
    point.y = top + EDGE
    event:location(point)
    hs.mouse.absolutePosition(point)
  end
  return false
end):start()
