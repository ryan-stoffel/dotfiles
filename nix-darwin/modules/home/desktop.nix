{ config, lib, ... }:
let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";
in
{
  # Live symlink: edit the repo, then `sketchybar --reload`.
  home.file.".config/sketchybar".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/sketchybar";

  # Omarchy's Everforest background (omarchy v3.0.0 themes/everforest/backgrounds)
  # on every display and Space that exists at activation time.
  home.activation.wallpaper = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run /usr/bin/osascript -e 'tell application "System Events" to set picture of every desktop to "${dotfiles}/wallpapers/everforest.jpg"' || true
  '';
}
