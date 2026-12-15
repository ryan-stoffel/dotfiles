{ lib, username, ... }:
{
  imports = [
    ./shell.nix
    ./git.nix
    ./finder.nix
    ./vscode.nix
    ./ghostty.nix
    ./aerospace.nix
    ./desktop.nix
    ./btop.nix
    ./bat.nix
    ./projects.nix
    ./ssh.nix
    ./layout.nix
  ];

  home.username = username;
  home.homeDirectory = "/Users/${username}";
  home.stateVersion = "24.05";
  home.sessionPath = [
    "$HOME/.npm-global/bin"
    "$HOME/.local/bin"
    "$HOME/.orbstack/bin"
  ];
  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
  };

  # Single home for all code projects. No code lives outside ~/Developer.
  home.activation.createDevFolders =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run mkdir -p \
        "$HOME/Developer/personal" \
        "$HOME/Developer/work" \
        "$HOME/Developer/school"
    '';
}
