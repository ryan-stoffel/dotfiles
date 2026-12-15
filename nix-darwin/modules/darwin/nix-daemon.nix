{ lib, ... }:
{
  # Mounts the Nix Store volume at boot. Replaces the installer's one-shot
  # `diskutil mount`: if that ran before the APFS volume was ready, /nix stayed
  # empty and every shell lost nix (/etc/zshenv and ~/.zshrc point into
  # /nix/store). This retries every 5s until the mount succeeds. It must not
  # reference /nix/store, since it runs before /nix exists. The fstab UUID is
  # uppercased because diskutil on macOS 27 no longer matches lowercase UUIDs.
  launchd.daemons.darwin-store.serviceConfig = {
    ProgramArguments = [
      "/bin/sh"
      "-c"
      ''
        /sbin/mount | /usr/bin/grep -q ' on /nix ' && exit 0
        uuid=$(/usr/bin/awk '$2 == "/nix" { sub("UUID=", "", $1); print $1 }' /etc/fstab | /usr/bin/tr a-f A-F)
        exec /usr/sbin/diskutil mount -mountPoint /nix "''${uuid:-Nix Store}"
      ''
    ];
    RunAtLoad = true;
    KeepAlive.SuccessfulExit = false;
    ThrottleInterval = 5;
  };

  # macOS updates replace /etc/zshrc, /etc/bashrc and /etc/zprofile with Apple's
  # copies. When their hash is new, nix-darwin aborts activation (at boot and on
  # rebuild) with "Unexpected files in /etc". Shell config is owned by Nix here,
  # so move Apple's copies aside first. Runs at boot via activate-system too.
  system.activationScripts.checks.text = lib.mkBefore ''
    for f in zshrc zshenv zprofile bashrc; do
      if [ -f "/etc/$f" ] && [ ! -L "/etc/$f" ]; then
        echo "moving macOS-restored /etc/$f to /etc/$f.before-nix-darwin" >&2
        mv -f "/etc/$f" "/etc/$f.before-nix-darwin"
      fi
    done
  '';

  # nix-darwin's own activation sometimes bootouts nix-daemon to swap in a new
  # store path and then fails to bootstrap it back (seen 2026-09-20, 2026-09-22:
  # rebuild fails with "could not connect to any lix socket"). Verify it's
  # actually loaded after every activation and re-bootstrap if not.
  system.activationScripts.postActivation.text = lib.mkAfter ''
    if ! /bin/launchctl print system/org.nixos.nix-daemon >/dev/null 2>&1; then
      echo "nix-daemon not loaded after activation; bootstrapping..."
      /bin/launchctl bootstrap system /Library/LaunchDaemons/org.nixos.nix-daemon.plist || true
    fi
  '';
}
