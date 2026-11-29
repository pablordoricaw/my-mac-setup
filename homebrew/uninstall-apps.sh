#!/usr/bin/env bash

# shellcheck source=lib/prompt.sh
source ./lib/prompt.sh

echo "⬇️ Unistalling applications with Homebrew..."
if ! confirm "Are you sure you want to proceed?"; then
  # skip without killing the calling shell when sourced; exit is for when it is run directly
  # shellcheck disable=SC2317
  return 0 2>/dev/null || exit 0
fi

if test "$(brew --version)" ; then
  brew uninstall --cask nikitabobko/tap/aerospace
  brew uninstall --cask adobe-acrobat-pro
  brew uninstall --cask dozer
  brew uninstall --cask elgato-control-center
  brew uninstall --cask google-chrome
  brew uninstall --cask iterm2
  brew uninstall --cask lastpass
  brew uninstall --cask miniconda
  brew uninstall --cask notion
  brew uninstall --cask rectangle
  brew uninstall --cask rocket
  brew uninstall --cask shapr3d
  brew uninstall --cask slack
  brew uninstall --cask snapmaker-luban
  brew uninstall --cask spotify
  brew uninstall --cask visual-studio-code
  brew uninstall --cask zoom
  echo "⭐️ Uninstalled Applications installed with Homebrew!"
else
  echo "❌ Can't uninstall applications"
  echo "  - Homebrew not installed or not in PATH"
fi
