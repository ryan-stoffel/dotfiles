{ config, ... }:
let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";
in
{
  # AeroSpace.app and borders come from Homebrew (modules/darwin/homebrew.nix) so
  # their Accessibility grant survives updates. Live symlink: edits apply on reload.
  home.file.".config/aerospace/aerospace.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/aerospace/aerospace.toml";
}
