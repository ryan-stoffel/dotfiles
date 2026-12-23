#!/bin/bash
# Set up the Rex look and the zsh prompt. Safe to run again. Maintained by Claude.
# Needs the Brewfile's Terminal section, and Rex closed (it reads these at launch).
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)/terminal"
if pgrep -xq Rex; then echo "Quit Rex first, then run this again."; exit 1; fi

LINE='source ~/.dotfiles/terminal/zshrc'
grep -qxF "$LINE" ~/.zshrc 2>/dev/null || echo "$LINE" >> ~/.zshrc

rex_set() { /usr/bin/defaults write com.superlogical.rex "Workspace.$1" "$2" "$3"; }

# Colors: this replaces Rex's list of custom themes, so add new ones to the file.
rex_set customThemes -data "$(/usr/bin/xxd -p "$DIR/catppuccin-mocha.json" | tr -d '\n')"
rex_set darkThemeID -string custom-8C230FB5-7DA6-484E-954A-01CD88EAFED4
rex_set appearance -string dark

rex_set terminalFontName -string "FiraCode Nerd Font Mono"
rex_set terminalFontPointSize -int 14
rex_set terminalCursorStyle -string bar
rex_set terminalPaddingX -int 20
rex_set terminalPaddingY -int 16

# See-through, blurred window. Rex hides these settings behind an experiment.
rex_set experiments.isAdvancedAppearanceEnabled -bool true
rex_set usesAdvancedCustomization -bool true
rex_set windowTransparencyPercent -int 25
rex_set windowBlurPercent -int 40
rex_set usesInactiveWindowStyles -bool false

# Pink edge around the active pane.
rex_set showsActivePaneBorder -bool true
rex_set activePaneBorderColor -string magenta
rex_set activePaneBorderOpacity -int 100
