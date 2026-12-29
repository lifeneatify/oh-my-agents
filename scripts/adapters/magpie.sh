#!/bin/sh
# Optional magpie adapter: mirror rendered core into magpie's library.
# Usage: magpie.sh [--check]
# Env: OMA_REPO_ROOT, OMA_RENDERED_AGENTS_MD, OMA_AGENTS_LIST, DRY_RUN
set -u

OH_MY_AGENTS_REPO_ROOT=$(CDPATH='' cd -- "$(dirname "$0")/../.." && pwd)
export OH_MY_AGENTS_REPO_ROOT
scripts=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
. "$scripts/lib.sh"

CHECK=false
for arg in "$@"; do
  case $arg in
    --check) CHECK=true ;;
  esac
done

if [ "$CHECK" = true ]; then
  if ! command -v magpie >/dev/null 2>&1; then
    log "warn  magpie not on PATH; skipping adapter check"
    exit 0
  fi
  if magpie library mcp show codegraph >/dev/null 2>&1; then
    log "ok    magpie mcp codegraph"
    exit 0
  fi
  log "FAIL  magpie mcp codegraph missing"
  exit 1
fi

if ! command -v magpie >/dev/null 2>&1; then
  log "warn  magpie not on PATH; install it to use this adapter"
  exit 0
fi

repo=${OMA_REPO_ROOT:-$REPO_ROOT}
rendered=${OMA_RENDERED_AGENTS_MD:-}
agents=${OMA_AGENTS_LIST:-gemini}

if [ -z "$rendered" ]; then
  rendered=$(mktemp)
  lang=$(chat_lang)
  sed "s/{{OH_MY_AGENTS_LANG}}/$lang/g" "$repo/AGENTS.md" > "$rendered"
fi

if [ "$DRY_RUN" = true ]; then
  log "dry   magpie library instructions set $rendered"
  log "dry   magpie library instructions agents $agents"
  log "dry   magpie library mcp add codegraph -- codegraph serve --mcp"
  log "dry   magpie library mcp agents codegraph $agents"
  log "dry   magpie library sync"
  exit 0
fi

magpie library instructions set "$rendered" || { log "warn  magpie instructions set failed" >&2; exit 1; }
magpie library instructions agents "$agents" 2>/dev/null || log "warn  magpie instructions agents failed" >&2

if ! magpie library mcp show codegraph >/dev/null 2>&1; then
  magpie library mcp add codegraph -- codegraph serve --mcp || log "warn  magpie mcp add failed" >&2
fi
magpie library mcp agents codegraph "$agents" 2>/dev/null || log "warn  magpie mcp agents failed" >&2

# Cursor uses a workspace-scoped path only when cursor is delegated here.
case ",$agents," in
  *,cursor,*)
    if ! magpie library mcp show codegraph-cursor >/dev/null 2>&1; then
      magpie library mcp add codegraph-cursor -- codegraph serve --mcp --path '${workspaceFolder}' || log "warn  magpie mcp add codegraph-cursor failed" >&2
    fi
    magpie library mcp agents codegraph-cursor cursor 2>/dev/null || true
    magpie library rtk install || log "warn  rtk install failed" >&2
    magpie library rtk on cursor >/dev/null 2>&1 || log "skip  rtk cursor"
    ;;
esac

magpie library sync || { log "warn  magpie library sync failed" >&2; exit 1; }
log "done  magpie adapter"
