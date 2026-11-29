#!/usr/bin/env bash

# Shared prompt helpers. Scripts run under bash (./installer.sh, via the shebang)
# and under zsh (sourced by hand), so prompts must work in both.

confirm() {
  # Ask a yes/no question and read a single key press; succeeds on y/Y.
  # zsh's `read -q` isn't valid in bash, and bash's `read -n` means something
  # else in zsh, so pick the one-character read for the running shell.
  # Usage: confirm "Proceed?" || return 0
  local reply=""
  printf '%s (y/n) ' "$1"
  if [ -n "${ZSH_VERSION:-}" ]; then
    read -r -k 1 reply
  else
    read -r -n 1 reply
  fi
  echo ""
  [[ $reply =~ ^[Yy]$ ]]
}
