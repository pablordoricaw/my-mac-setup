#!/usr/bin/env bash

dotfiles_repo=pablordoricaw/my-macos-dotfiles.git

# Profile (work|personal): argument from installer.sh, else $PROFILE. Passed to
# chezmoi as the pre-answered "profile" prompt; when empty, chezmoi asks.
profile="${1:-${PROFILE:-}}"
profile_args=()
if [ -n "$profile" ]; then
  profile_args=(--promptChoice "profile=${profile}")
fi

if test "$(chezmoi --version)"
  then
  echo "⬇️ Downloading Dotfiles from the GitHub repo ${dotfiles_repo}..."
  echo "🗝️ Having SSH Keys setup is needed for this step."
  read -r -q "REPLY?Do you have SSH Keys setup (y/n)";
  echo "";
  
  echo "🗝️ Downloading Dotfiles..."
  chezmoi init --apply "${profile_args[@]}" git@github.com:${dotfiles_repo}
else
  echo "❌ chezmoi is not installed."
  echo "  - run brew install chezmoi to install it."
fi
