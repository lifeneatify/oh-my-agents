#!/bin/sh
# Remove retired vendor skills installed before vendor-manifest.lock existed.
# Usage: prune-legacy.sh [--dry-run] [--yes] [--targets=a,b]
set -u

. "$(CDPATH='' cd -- "$(dirname "$0")" && pwd)/lib.sh"

TARGETS=${OH_MY_AGENTS_TARGETS:-cursor,opencode,claude,codex}
ASSUME_YES=false
for arg in "$@"; do
  case $arg in
    --dry-run) DRY_RUN=true ;;
    --yes) ASSUME_YES=true ;;
    --targets=*) TARGETS=${arg#--targets=} ;;
    -h | --help)
      cat <<'EOF'
Usage: prune-legacy.sh [options]

  --dry-run        Print actions only
  --yes            Confirm removal (required unless --dry-run)
  --targets=a,b    Targets (default: cursor,opencode,claude,codex)
EOF
      exit 0
      ;;
    *) log "unknown option: $arg" >&2; exit 1 ;;
  esac
done

if [ "$DRY_RUN" != true ] && [ "$ASSUME_YES" != true ]; then
  log "refusing to remove skills without --yes (use --dry-run to preview)" >&2
  exit 1
fi

normalize_overlay

dests="$AGENTS_SKILLS_DIR"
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
  [ -n "$TARGET_SKILLS_DIR" ] && dests="$dests $TARGET_SKILLS_DIR"
  IFS=,
done
IFS=$old_ifs

retired='ask-matt grill-with-docs to-issues deploy-to-vercel git-workflow design-taste-frontend'
stamp=$(date +%Y%m%d-%H%M%S)
backup_dir="$BACKUP_ROOT/legacy-prune-$stamp"
backup_used=false

remove_path() {
  path=$1
  bucket=$2
  if [ ! -e "$path" ] && [ ! -L "$path" ]; then
    return 0
  fi
  if [ "$DRY_RUN" = true ]; then
    log "dry   prune $path"
    return 0
  fi
  if [ -L "$path" ]; then
    rm -f "$path"
    log "prune $path"
    return 0
  fi
  dest_dir="$backup_dir/$bucket"
  if mkdir -p "$dest_dir" && mv "$path" "$dest_dir/$(basename "$path")"; then
    backup_used=true
    log "prune $path -> $dest_dir/$(basename "$path")"
  else
    log "warn  failed to move $path to backup; left in place" >&2
  fi
}

for name in $retired; do
  for dest in $dests; do
    link="$dest/$name"
    [ -L "$link" ] || continue
    target=$(readlink "$link")
    case $target in
      "$AGENTS_SKILLS_DIR/$name" | "$AGENTS_SKILLS_DIR/$name/" | \
      "$VENDOR_DIR/$name" | "$VENDOR_DIR/$name/")
        if [ "$DRY_RUN" = true ]; then
          log "dry   prune $link"
        else
          rm -f "$link"
          log "prune $link"
        fi
        ;;
    esac
  done
  remove_path "$AGENTS_SKILLS_DIR/$name" agents
  remove_path "$VENDOR_DIR/$name" vendor
done

if [ "$backup_used" = true ]; then
  log "backup $backup_dir"
fi
log "done  legacy prune"
