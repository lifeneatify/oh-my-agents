#!/bin/sh
# Install / sync oh-my-agents: native file sync + vendor skills + validate.
# Homebrew casks from Brewfile are opt-in with --brew.
# Usage: install.sh [options]
set -u

scripts=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
. "$scripts/lib.sh"

DO_VENDOR=true
DO_BREW=false
DO_VALIDATE=true
ADAPTERS=
ADAPTER_AGENTS=
TARGETS=${OH_MY_AGENTS_TARGETS:-cursor,opencode,claude,codex}

usage() {
  cat <<'EOF'
Usage: install.sh [options]

  --dry-run                 Print actions only
  --targets=a,b             Sync targets (default: cursor,opencode,claude,codex)
  --overlay=DIR             Merge machine/corp overlay (see overlays/office.example)
  --no-vendor               Skip vendor skills
  --brew                    Install Homebrew casks from Brewfile (macOS)
  --no-validate             Skip validate.sh at the end
  --adapters=a,b            Run optional adapters under scripts/adapters/
  --adapter-agents=a,b      Agents delegated to adapters (must not overlap targets)
  -h, --help                Show help
EOF
}

for arg in "$@"; do
  case $arg in
    --dry-run) DRY_RUN=true ;;
    --no-vendor) DO_VENDOR=false ;;
    --brew) DO_BREW=true ;;
    --no-validate) DO_VALIDATE=false ;;
    --targets=*) TARGETS=${arg#--targets=} ;;
    --overlay=*) OVERLAY=${arg#--overlay=} ;;
    --adapters=*) ADAPTERS=${arg#--adapters=} ;;
    --adapter-agents=*) ADAPTER_AGENTS=${arg#--adapter-agents=} ;;
    -h | --help) usage; exit 0 ;;
    *) log "unknown option: $arg" >&2; usage >&2; exit 1 ;;
  esac
done

export DRY_RUN OVERLAY
export OH_MY_AGENTS_OVERLAY="$OVERLAY"
normalize_overlay

if [ -n "$ADAPTERS" ]; then
  if [ -z "$ADAPTER_AGENTS" ]; then
    ADAPTER_AGENTS=${OH_MY_AGENTS_ADAPTER_AGENTS:-}
  fi
  if [ -z "$ADAPTER_AGENTS" ]; then
    log "adapter-agents is required with --adapters (agents delegated to the adapter)" >&2
    exit 1
  fi
  old_ifs=$IFS
  IFS=,
  for a in $ADAPTER_AGENTS; do
    IFS=$old_ifs
    a=$(printf '%s' "$a" | tr -d ' ')
    for t in $TARGETS; do
      if [ "$(printf '%s' "$t" | tr -d ' ')" = "$a" ]; then
        log "ownership conflict: $a is both a native target and an adapter agent" >&2
        exit 1
      fi
    done
    IFS=,
  done
  IFS=$old_ifs
fi

CREATED_LINKS_FILE=$(mktemp)
export OH_MY_AGENTS_CREATED_LINKS_FILE="$CREATED_LINKS_FILE"
INSTALL_OK=false
cleanup() {
  status=$?
  if [ "$INSTALL_OK" != true ]; then
    rollback_created_links
  fi
  rm -f "$CREATED_LINKS_FILE"
  return "$status"
}
trap cleanup EXIT

log "==> oh-my-agents install"
log "    root=$REPO_ROOT"
log "    targets=$TARGETS dry_run=$DRY_RUN brew=$DO_BREW vendor=$DO_VENDOR"
[ -n "$OVERLAY" ] && log "    overlay=$OVERLAY"

sh "$scripts/sync.sh" "$TARGETS" || exit 1

if [ -n "$ADAPTERS" ]; then
  rendered=$(mktemp)
  lang=$(chat_lang)
  sed "s/{{OH_MY_AGENTS_LANG}}/$lang/g" "$(core_file AGENTS.md)" > "$rendered"
  if [ -n "$OVERLAY" ] && [ -f "$OVERLAY/AGENTS.append.md" ]; then
    printf '\n' >> "$rendered"
    cat "$OVERLAY/AGENTS.append.md" >> "$rendered"
  fi
  old_ifs=$IFS
  IFS=,
  for adapter in $ADAPTERS; do
    IFS=$old_ifs
    adapter=$(printf '%s' "$adapter" | tr -d ' ')
    [ -n "$adapter" ] || continue
    script="$scripts/adapters/$adapter.sh"
    if [ ! -f "$script" ]; then
      log "warn  adapter not found: $script" >&2
      continue
    fi
    log "── adapter $adapter ──"
    OMA_REPO_ROOT="$REPO_ROOT" \
    OMA_RENDERED_AGENTS_MD="$rendered" \
    OMA_AGENTS_LIST="$ADAPTER_AGENTS" \
    DRY_RUN="$DRY_RUN" \
      sh "$script" || log "warn  adapter $adapter failed" >&2
    IFS=,
  done
  IFS=$old_ifs
  rm -f "$rendered"
fi

if [ "$DO_BREW" = true ]; then
  sh "$scripts/brew.sh" || log "warn  Homebrew packages were not all installed" >&2
fi

if [ "$DO_VENDOR" = true ]; then
  sh "$scripts/vendor.sh" "--targets=$TARGETS" || log "warn  vendor skills were not all installed" >&2
fi

INSTALL_OK=true
if [ "$DO_VALIDATE" = true ] && [ "$DRY_RUN" != true ]; then
  if ! sh "$scripts/validate.sh" "$TARGETS"; then
    log "warn  validate reported issues" >&2
    exit 1
  fi
fi
log "done  install"
log "done  restart agents so they reload MCP and instructions"
