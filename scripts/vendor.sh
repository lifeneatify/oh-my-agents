#!/bin/sh
# Install public skills from a manifest. Skips skills that already exist.
# Usage: vendor.sh [--dry-run] [manifest]
set -u

. "$(CDPATH= cd -- "$(dirname "$0")" && pwd)/lib.sh"

DRY_RUN=${DRY_RUN:-false}
manifest="$REPO_ROOT/vendor-skills.txt"
for arg in "$@"; do
  case $arg in
    --dry-run) DRY_RUN=true ;;
    *) manifest=$arg ;;
  esac
done

dests="$AGENTS_SKILLS_DIR $HOME/.claude/skills $HOME/.cursor/skills $HOME/.config/opencode/skills $HOME/.grok/skills $HOME/.codex/skills"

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

while read -r token skill rest; do
  [ -n "${token:-}" ] || continue
  case $token in
    \#*) continue ;;
  esac
  if [ -z "${skill:-}" ]; then
    log "warn  $token: missing skill name" >&2
    continue
  fi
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
done < "$manifest"

log "done  vendor skills"
