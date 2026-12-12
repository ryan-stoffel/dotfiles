# Homebrew settings and apps shared by every Mac. Per-machine apps live in
# hosts/<host>/homebrew.nix and are appended to these lists.
{ config, lib, pkgs, ... }:
let
  user = config.system.primaryUser;
  trustJson = builtins.toJSON {
    trustedtaps = [ "ryan-stoffel/taps" "youssofal/mtplx" "nikitabobko/tap" "felixkratz/formulae" ];
    trustedcasks = [
      "ryan-stoffel/taps/caffeine"
      "ryan-stoffel/taps/tidy"
      "ryan-stoffel/taps/auto-peer-evals"
      "nikitabobko/tap/aerospace"
    ];
  };
in
{
  homebrew = {
    enable = true;
    onActivation.autoUpdate = false;
    onActivation.upgrade = false;
    onActivation.cleanup = "uninstall";
    onActivation.extraEnv = {
      HOMEBREW_NO_ENV_HINTS = "1";
    };

    taps = [
      {
        name = "ryan-stoffel/taps";
        trusted = true;
      }
      {
        name = "youssofal/mtplx";
        trusted = true;
      }
      {
        name = "nikitabobko/tap";
        trusted = true;
      }
      {
        name = "felixkratz/formulae";
        trusted = true;
      }
    ];

    casks = [
      # launcher, tiling and productivity
      "raycast"
      "nikitabobko/tap/aerospace"

      # terminal
      "ghostty"

      # dev
      "tailscale-app"
      "visual-studio-code"
      "orbstack"
      "claude"
      "claude-code@latest"
      "codex"
      "antigravity-cli"
      "chatgpt"
      "android-studio"

      # browsers
      "zen"
      "helium-browser"

      # communication
      "slack"
      "discord"

      # notes
      "obsidian"

      # utilities
      "1password"
      "1password-cli"
      "mysides"
      "homerow"
      "ryan-stoffel/taps/caffeine"
      "ryan-stoffel/taps/tidy"
      "ryan-stoffel/taps/auto-peer-evals"
      "shottr"

      # media
      "spotify"
      "kap"
    ];

    brews = [
      "mas"
      "xcodes"
      "glab"
      "youssofal/mtplx/mtplx"
      "felixkratz/formulae/borders"
    ];

    # Every mas app must stay listed here. `cleanup = "uninstall"` removes any
    # installed App Store app missing from the Brewfile.
    masApps = {
      "Xcode" = 497799835;
    };
  };

  system.activationScripts.preActivation.text = lib.mkAfter ''
    user="${user}"
    user_home=$(/usr/bin/dscl . -read "/Users/$user" NFSHomeDirectory 2>/dev/null | /usr/bin/awk 'NF==2 {print $2}')
    user_home="''${user_home:-/Users/$user}"
    trust_json='${trustJson}'

    for home in "$user_home" /var/root; do
      /bin/mkdir -p "$home/.homebrew"
      printf '%s\n' "$trust_json" > "$home/.homebrew/trust.json"
    done
    /usr/sbin/chown -R "$user":staff "$user_home/.homebrew"
  '';
}
