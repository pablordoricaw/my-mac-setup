#!/usr/bin/env bash

# shellcheck source=lib/prompt.sh
source ./lib/prompt.sh

echo "⬇️  Uninstalling Homebrew..."
if ! confirm "Are you sure you want to proceed?"; then
  # skip without killing the calling shell when sourced; exit is for when it is run directly
  # shellcheck disable=SC2317
  return 0 2>/dev/null || exit 0
fi

if test "$(brew --version)"  
  then
  sudo -v
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/uninstall.sh)" \
  && \
  echo "🔁 Deleting /opt/homebrew" && \
  sudo rm -rf /opt/homebrew && \
  echo "⭐️ Uninstalled Homebrew!"
else
  echo "⭐️ Homebrew is already uninstalled!"
fi
