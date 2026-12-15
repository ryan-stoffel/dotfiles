{ ... }:
{
  # SketchyBar replaces the macOS menu bar with an Omarchy-style bar. It reads
  # ~/.config/sketchybar/sketchybarrc, linked by modules/home/desktop.nix.
  services.sketchybar.enable = true;

  # Hide the macOS menu bar so only SketchyBar shows. It still slides in when the
  # pointer touches the top edge.
  system.defaults.NSGlobalDomain._HIHideMenuBar = true;
}
