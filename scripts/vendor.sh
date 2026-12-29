#!/bin/sh
# Install public skills from a manifest. Skips skills that already exist.
# Usage: vendor.sh [--dry-run] [--no-prune] [--targets=a,b] [--lock-file=FILE] [manifest]
set -u

. "$(CDPATH='' cd -- "$(dirname "$0")" && pwd)/lib.sh"

DRY_RUN=${DRY_RUN:-false}
TARGETS=${OH_MY_AGENTS_TARGETS:-cursor,opencode,claude,codex}
LOCK_FILE=${OH_MY_AGENTS_VENDOR_LOCK:-"$(dirname "$VENDOR_DIR")/vendor-manifest.lock"}
lock_explicit=false
if [ -n "${OH_MY_AGENTS_VENDOR_LOCK:-}" ]; then
  lock_explicit=true
fi
manifest="$REPO_ROOT/vendor-skills.txt"
custom_manifest=false
DO_PRUNE=true
for arg in "$@"; do
  case $arg in
    --dry-run) DRY_RUN=true ;;
    --no-prune) DO_PRUNE=false ;;
    --targets=*) TARGETS=${arg#--targets=} ;;
    --lock-file=*) LOCK_FILE=${arg#--lock-file=}; lock_explicit=true ;;
    *) manifest=$arg; custom_manifest=true ;;
  esac
done

manage_lock=true
if [ "$custom_manifest" = true ] && [ "$lock_explicit" = false ]; then
  manage_lock=false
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

if [ ! -f "$manifest" ]; then
  log "missing $manifest" >&2
  exit 1
fi

link_into_agents() {
  skill=$1
  source=$2
  for dest in $dests; do
    run mkdir -p "$dest"
    if [ "$DRY_RUN" = true ]; then
      continue
    fi
    ln -sfn "$source" "$dest/$skill"
  done
}

skill_present() {
  skill=$1
  for base in "$AGENTS_SKILLS_DIR" "$VENDOR_DIR"; do
    if [ -s "$base/$skill/SKILL.md" ]; then
      return 0
    fi
  done
  return 1
}

install_raw() {
  url=$1
  skill=$2
  case $url in
    https://raw.githubusercontent.com/*/*/*/*)
      commit=$(printf '%s' "$url" | sed -E 's|https://raw\.githubusercontent\.com/[^/]+/[^/]+/([^/]+)/.*|\1|')
      case $commit in
        *[!0-9a-f]*|"") log "warn  raw $skill: URL must pin a commit hash" >&2; return 0 ;;
      esac
      ;;
    *)
      log "warn  raw $skill: unsupported URL $url" >&2
      return 0
      ;;
  esac
  dir="$VENDOR_DIR/$skill"
  if [ -s "$dir/SKILL.md" ]; then
    log "ok    raw $skill"
    link_into_agents "$skill" "$dir"
    return 0
  fi
  log "get   raw $skill"
  if [ "$DRY_RUN" = true ]; then
    log "dry   curl $url -> $dir/SKILL.md"
    return 0
  fi
  mkdir -p "$dir"
  tmp=$(mktemp)
  if ! curl -fsSL "$url" -o "$tmp"; then
    log "warn  raw $skill: download failed" >&2
    rm -f "$tmp"
    return 0
  fi
  sed '/^model:[[:space:]]*opus$/d' "$tmp" > "$dir/SKILL.md"
  rm -f "$tmp"
  link_into_agents "$skill" "$dir"
}

current_list=$(mktemp)
trap 'rm -f "$current_list"' EXIT

process_manifest() {
  file=$1
  while read -r token skill _rest; do
    [ -n "${token:-}" ] || continue
    case $token in
      \#*) continue ;;
    esac
    if [ -z "${skill:-}" ]; then
      log "warn  $token: missing skill name" >&2
      continue
    fi
    printf '%s\n' "$skill" >> "$current_list"
    case $token in
      raw:*)
        install_raw "${token#raw:}" "$skill"
        ;;
      *)
        if skill_present "$skill"; then
          log "ok    $token $skill"
          if [ -d "$AGENTS_SKILLS_DIR/$skill" ]; then
            link_into_agents "$skill" "$AGENTS_SKILLS_DIR/$skill"
          elif [ -d "$VENDOR_DIR/$skill" ]; then
            link_into_agents "$skill" "$VENDOR_DIR/$skill"
          fi
          continue
        fi
        if [ "$DRY_RUN" = true ]; then
          log "dry   npx skills add $token --skill $skill -g -y"
          continue
        fi
        if ! command -v npx >/dev/null 2>&1; then
          log "warn  npx not on PATH; skipping $token $skill" >&2
          continue
        fi
        log "add   $token $skill"
        npx --yes skills add "$token" --skill "$skill" -g -y </dev/null || log "warn  $token $skill failed" >&2
        if [ -d "$AGENTS_SKILLS_DIR/$skill" ]; then
          link_into_agents "$skill" "$AGENTS_SKILLS_DIR/$skill"
        fi
        ;;
    esac
  done < "$file"
}

prune_removed_skills() {
  [ -f "$LOCK_FILE" ] || return 0
  while IFS= read -r old_skill; do
    [ -n "$old_skill" ] || continue
    case $old_skill in
      */* | .* | *".."*) continue ;;
    esac
    if grep -Fxq "$old_skill" "$current_list"; then
      continue
    fi
    if [ "$DRY_RUN" = true ]; then
      log "dry   prune vendor $old_skill"
      continue
    fi
    for dest in $dests; do
      link="$dest/$old_skill"
      [ -L "$link" ] || continue
      target=$(readlink "$link")
      case $target in
        "$AGENTS_SKILLS_DIR/$old_skill" | "$AGENTS_SKILLS_DIR/$old_skill/" | \
        "$VENDOR_DIR/$old_skill" | "$VENDOR_DIR/$old_skill/")
          rm -f "$link"
          log "prune $link"
          ;;
      esac
    done
    if [ -e "$AGENTS_SKILLS_DIR/$old_skill" ] || [ -L "$AGENTS_SKILLS_DIR/$old_skill" ]; then
      rm -rf "${AGENTS_SKILLS_DIR:?}/$old_skill"
      log "prune $AGENTS_SKILLS_DIR/$old_skill"
    fi
    if [ -e "$VENDOR_DIR/$old_skill" ] || [ -L "$VENDOR_DIR/$old_skill" ]; then
      rm -rf "${VENDOR_DIR:?}/$old_skill"
      log "prune $VENDOR_DIR/$old_skill"
    fi
  done < "$LOCK_FILE"
}

process_manifest "$manifest"
if [ "$custom_manifest" = false ] && [ -n "$OVERLAY" ] && [ -f "$OVERLAY/vendor-skills.txt" ]; then
  process_manifest "$OVERLAY/vendor-skills.txt"
fi

if [ "$manage_lock" = false ]; then
  log "note  custom manifest: lock and prune disabled (use --lock-file=FILE to manage)"
else
  if [ "$DO_PRUNE" = true ]; then
    prune_removed_skills
  fi
  if [ "$DRY_RUN" != true ]; then
    mkdir -p "$(dirname "$LOCK_FILE")"
    sort -u "$current_list" > "$LOCK_FILE"
  fi
fi

log "done  vendor skills"
