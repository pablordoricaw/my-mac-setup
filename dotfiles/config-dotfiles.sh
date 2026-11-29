#!/usr/bin/env bash

# Where the dotfiles come from and where they're cloned. The clone is chezmoi's
# source directory and the checkout you edit, commit and push from.
dotfiles_repo="${DOTFILES_REPO:-git@github.com:pablordoricaw/my-macos-dotfiles.git}"
dotfiles_dir="${DOTFILES_DIR:-$HOME/Documents/Projects/my-macos-dotfiles}"

# Profile: argument from installer.sh, else $PROFILE, else "personal". Passed to
# chezmoi as the pre-answered "profile" prompt.
# shellcheck source=lib/profile.sh
source ./lib/profile.sh
# shellcheck source=lib/prompt.sh
source ./lib/prompt.sh
resolve_profile "$1" || exit 1

if test "$(chezmoi --version)"
  then
  echo "⬇️ Downloading Dotfiles from ${dotfiles_repo}..."
  echo "🗝️ Having SSH Keys setup is needed for this step."
  if ! confirm "Do you have SSH Keys setup?"; then
    echo "⏭️ Skipping dotfiles: set up SSH keys, then re-run this step."
    # skip this step without killing the parent installer when sourced; exit is for when it is run directly
    # shellcheck disable=SC2317
    return 0 2>/dev/null || exit 0
  fi

  echo "🗝️ Downloading Dotfiles into ${dotfiles_dir} (profile '${PROFILE}')..."
  # Clones only when dotfiles_dir isn't a checkout yet; an existing clone is reused.
  if chezmoi init --apply --source "$dotfiles_dir" --promptChoice "profile=${PROFILE}" "$dotfiles_repo"; then
    echo "⭐ Dotfiles applied for profile '${PROFILE}' from ${dotfiles_dir}"
  else
    echo "❌ chezmoi couldn't set up the dotfiles from ${dotfiles_repo}."
  fi
else
  echo "❌ chezmoi is not installed."
  echo "  - run brew install chezmoi to install it."
fi
