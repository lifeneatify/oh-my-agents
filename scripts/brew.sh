#!/bin/sh
# Install Homebrew casks declared in Brewfile. Skips installed packages.
# Usage: brew.sh [--dry-run] [Brewfile]
set -u

. "$(CDPATH='' cd -- "$(dirname "$0")" && pwd)/lib.sh"

brewfile="$REPO_ROOT/Brewfile"
for arg in "$@"; do
  case $arg in
    --dry-run) DRY_RUN=true ;;
    -*) log "unknown option: $arg" >&2; exit 1 ;;
    *) brewfile=$arg ;;
  esac
done

if [ ! -f "$brewfile" ]; then
  log "missing $brewfile" >&2
  exit 1
fi

if [ "$(uname -s)" != "Darwin" ]; then
  log "skip  Homebrew casks (macOS only)"
  exit 0
fi

if ! command -v brew >/dev/null 2>&1; then
  log "skip  brew not on PATH; Homebrew packages not installed"
  exit 0
fi

if [ "$DRY_RUN" = true ]; then
  log "dry   brew bundle --no-upgrade --file=$brewfile"
  exit 0
fi

log "brew  $brewfile"
brew bundle --no-upgrade --file="$brewfile" || {
  log "warn  brew bundle failed for $brewfile" >&2
  exit 1
}
log "done  brew packages"
