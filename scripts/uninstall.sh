#!/bin/sh
# Remove oh-my-agents skill symlinks. Optionally restore files from the latest backup.
# Usage: uninstall.sh [--restore-backup] [--dry-run] [--targets=cursor,opencode]
set -u

. "$(CDPATH='' cd -- "$(dirname "$0")" && pwd)/lib.sh"

TARGETS=${OH_MY_AGENTS_TARGETS:-cursor,opencode,claude,codex}
RESTORE=false
for arg in "$@"; do
  case $arg in
    --dry-run) DRY_RUN=true ;;
    --restore-backup) RESTORE=true ;;
    --targets=*) TARGETS=${arg#--targets=} ;;
    -h | --help)
      cat <<'EOF'
Usage: uninstall.sh [options]

  --dry-run            Print actions only
  --targets=a,b        Targets (default: cursor,opencode,claude,codex)
  --restore-backup     Restore files from newest backup stamp
EOF
      exit 0
      ;;
    *) log "unknown option: $arg" >&2; exit 1 ;;
  esac
done

normalize_overlay

remove_owned_skill_links() {
  dir=$1
  [ -d "$dir" ] || return 0
  for link in "$dir"/*; do
    [ -L "$link" ] || continue
    name=$(basename "$link")
    target=$(readlink "$link")
    owned=false
    case $target in
      "$REPO_ROOT/skills/$name" | "$REPO_ROOT/skills/$name/" | *"/oh-my-agents/skills/$name" | *"/oh-my-agents/skills/$name/")
        owned=true ;;
    esac
    if [ -n "$OVERLAY" ]; then
      case $target in
        "$OVERLAY/skills/$name" | "$OVERLAY/skills/$name/") owned=true ;;
      esac
    fi
    if [ "$owned" = true ]; then
      run rm -f "$link"
      log "rm    $link"
    fi
  done
}

restore_latest_backup() {
  if [ ! -d "$BACKUP_ROOT" ]; then
    log "warn  no backups under $BACKUP_ROOT"
    return 0
  fi
  latest=$(ls -1 "$BACKUP_ROOT" | sort | tail -1)
  [ -n "$latest" ] || { log "warn  backup dir empty"; return 0; }
  src="$BACKUP_ROOT/$latest"
  log "restore from $src"
  find "$src" -type f | while IFS= read -r f; do
    rel=${f#"$src/"}
    dest="$HOME/$rel"
    if [ "$DRY_RUN" = true ]; then
      log "dry   restore $dest"
      continue
    fi
    mkdir -p "$(dirname "$dest")"
    cp "$f" "$dest"
    log "rest  $dest"
  done
}

log "==> oh-my-agents uninstall"
old_ifs=$IFS
IFS=,
for t in $TARGETS; do
  IFS=$old_ifs
  t=$(printf '%s' "$t" | tr -d ' ')
  [ -n "$t" ] || continue
  envfile="$REPO_ROOT/targets/${t}.env"
  [ -f "$envfile" ] || continue
  TARGET_SKILLS_DIR=
  # shellcheck disable=SC1090
  . "$envfile"
  log "── uninstall $TARGET_NAME ──"
  remove_owned_skill_links "$TARGET_SKILLS_DIR"
done
IFS=$old_ifs
remove_owned_skill_links "$AGENTS_SKILLS_DIR"

if [ "$RESTORE" = true ]; then
  restore_latest_backup
else
  log "note  MCP/AGENTS/hooks left in place (use --restore-backup to restore last backups)"
fi
log "done  uninstall"
