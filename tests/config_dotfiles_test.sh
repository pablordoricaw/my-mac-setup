#!/usr/bin/env bash
#
# Tests the dotfiles step (dotfiles/config-dotfiles.sh) through its interface:
# the script sourced from zsh with an optional profile argument, as the
# installer does. Never touches the real $HOME, chezmoi config, or network.
#
# Usage: tests/config_dotfiles_test.sh
#   MY_MACOS_DOTFILES_DIR=/path/to/my-macos-dotfiles  local checkout used as
#                                                     DOTFILES_REPO (default: sibling dir)
#
# Needs chezmoi, git, zsh and expect (all present on macOS once chezmoi is installed).

set -u

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
MY_MACOS_DOTFILES_DIR="${MY_MACOS_DOTFILES_DIR:-$REPO_DIR/../my-macos-dotfiles}"

command -v chezmoi >/dev/null || { echo "chezmoi is not installed" >&2; exit 1; }
command -v expect >/dev/null || { echo "expect is not installed" >&2; exit 1; }
[ -d "$MY_MACOS_DOTFILES_DIR/.git" ] \
  || { echo "my-macos-dotfiles checkout not found at $MY_MACOS_DOTFILES_DIR" >&2; exit 1; }

failures=0
passes=0
sandboxes=()
cleanup() { local d; for d in "${sandboxes[@]:-}"; do [ -n "$d" ] && rm -rf "$d"; done; }
trap cleanup EXIT

pass() { passes=$((passes + 1)); }
fail() { failures=$((failures + 1)); echo "  ✗ $*"; }
check() { # check "description" command...
  local desc="$1"; shift
  if "$@"; then pass; else fail "$desc"; return 1; fi
}

# ---- seam: run the dotfiles step in a scratch home ----------------------------

# Sets: T (scratch root), H (home), CFG (XDG config home), DIR (DOTFILES_DIR),
#       REPO (DOTFILES_REPO, a local repo standing in for GitHub)
new_sandbox() {
  T="$(mktemp -d "${TMPDIR:-/tmp}/config-dotfiles-test.XXXXXX")"
  T="$(cd "$T" && pwd -P)"
  sandboxes+=("$T")
  H="$T/home" CFG="$T/config" DIR="$T/dotfiles-clone" REPO="$T/dotfiles-origin"
  mkdir -p "$H" "$CFG"
  # Committed dotfiles, minus externals (they download oh-my-zsh from the network).
  git clone -q "$MY_MACOS_DOTFILES_DIR" "$REPO"
  git -C "$REPO" rm -q --ignore-unmatch .chezmoiexternal.toml
  git -C "$REPO" -c core.hooksPath=/dev/null -c user.name=test -c user.email=test@example.com \
    commit -q --allow-empty -m "test: drop externals"
}

# run_step <answer to the SSH prompt> [profile...]
# Sources the step from a shell as a caller does, then prints a marker, so
# STEP_LOG shows whether control came back to the caller. The shell is zsh
# (sourcing by hand) unless STEP_SHELL=bash (./installer.sh, via its shebang).
run_step() {
  local answer="$1"; shift
  STEP_LOG="$T/step.log"
  env -u ZDOTDIR -u XDG_DATA_HOME -u XDG_STATE_HOME -u GIT_CONFIG_GLOBAL -u PROFILE \
    HOME="$H" XDG_CONFIG_HOME="$CFG" XDG_CACHE_HOME="$T/cache" GIT_CONFIG_NOSYSTEM=1 \
    DOTFILES_DIR="$DIR" DOTFILES_REPO="$REPO" \
    ANSWER="$answer" STEP_CWD="$REPO_DIR" STEP_SHELL="${STEP_SHELL:-zsh -f}" \
    expect -f - -- "$@" >"$STEP_LOG" 2>&1 <<'EOF'
set timeout 30
log_user 1
spawn {*}$env(STEP_SHELL) -c {cd "$STEP_CWD" && source ./dotfiles/config-dotfiles.sh "$@"; echo "STEP_""RETURNED rc=$?"} caller {*}$argv
expect {
  "(y/n)" { send -- $env(ANSWER); exp_continue }
  timeout { puts "TIMEOUT"; exit 124 }
  eof
}
lassign [wait] pid spawnid oserr code
exit $code
EOF
  STEP_RC=$?
}

show_log() { tr '\r' '\n' <"$STEP_LOG" | grep -v '^[[:space:]]*$' | tail -n 20 | sed 's/^/      /'; }

# ---- assertions ---------------------------------------------------------------

chezmoi_config() { echo "$CFG/chezmoi/chezmoi.toml"; }
toml_value_is() { grep -Eq "^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"$2\"" "$(chezmoi_config)" 2>/dev/null; }

cloned_at() { [ -d "$1/.git" ] && [ -f "$1/.chezmoi.toml.tmpl" ]; }
recorded_profile_is() { toml_value_is profile "$1"; }
recorded_source_is() { toml_value_is sourceDir "$1"; }

nothing_set_up() {
  [ ! -e "$DIR" ] && [ ! -e "$(chezmoi_config)" ] && [ ! -e "$H/.local/share/chezmoi" ] \
    && [ ! -e "$H/.zshrc" ]
}
step_failed() { [ "$STEP_RC" -ne 0 ] && ! grep -q STEP_RETURNED "$STEP_LOG"; }
step_returned_ok() { [ "$STEP_RC" -eq 0 ] && grep -q "STEP_RETURNED rc=0" "$STEP_LOG"; }
log_mentions() { grep -q -- "$1" "$STEP_LOG"; }

# ---- tests --------------------------------------------------------------------

test_profile_handoff() { # test_profile_handoff <profile>
  echo "▶ $1 profile"
  new_sandbox
  run_step y "$1"
  check "$1: cloned into DOTFILES_DIR"         cloned_at "$DIR" || show_log
  check "$1: profile recorded"                 recorded_profile_is "$1"
  check "$1: sourceDir is DOTFILES_DIR"        recorded_source_is "$DIR"
}

test_default_profile() {
  echo "▶ no profile given"
  new_sandbox
  run_step y
  check "default: personal recorded"           recorded_profile_is personal || show_log
}

test_unknown_profile() {
  echo "▶ unknown profile"
  new_sandbox
  run_step y work2
  check "unknown: step fails"                  step_failed || show_log
  check "unknown: lists work"                  log_mentions "- work"
  check "unknown: lists personal"              log_mentions "- personal"
  check "unknown: nothing cloned or configured" nothing_set_up
}

test_ssh_declined() {
  echo "▶ SSH keys not set up"
  new_sandbox
  run_step n work
  check "declined: control returns to caller"  step_returned_ok || show_log
  check "declined: nothing cloned or configured" nothing_set_up
}

test_sourced_from_bash() {
  echo "▶ sourced from bash (./installer.sh)"
  new_sandbox
  STEP_SHELL=bash run_step y work
  check "bash: cloned into DOTFILES_DIR"       cloned_at "$DIR" || show_log
  check "bash: profile recorded"               recorded_profile_is work
  new_sandbox
  STEP_SHELL=bash run_step n work
  check "bash declined: control returns"       step_returned_ok || show_log
  check "bash declined: nothing set up"        nothing_set_up
}

test_rerun_reuses_clone() {
  echo "▶ re-run with an existing clone"
  new_sandbox
  run_step y work
  echo "unpushed work" >"$DIR/marker.txt"
  run_step y work
  check "re-run: control returns to caller"    step_returned_ok || show_log
  check "re-run: existing clone kept"          [ -f "$DIR/marker.txt" ]
  check "re-run: no second clone"              [ ! -e "$H/.local/share/chezmoi" ]
  check "re-run: sourceDir is DOTFILES_DIR"    recorded_source_is "$DIR"
}

test_profile_handoff work
test_profile_handoff personal
test_default_profile
test_unknown_profile
test_ssh_declined
test_rerun_reuses_clone
test_sourced_from_bash

echo ""
echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
