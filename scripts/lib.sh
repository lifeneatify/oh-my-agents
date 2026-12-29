#!/bin/sh
# Shared helpers for oh-my-agents scripts.
# shellcheck shell=sh

if [ -n "${OH_MY_AGENTS_REPO_ROOT:-}" ]; then
  REPO_ROOT=$OH_MY_AGENTS_REPO_ROOT
else
  REPO_ROOT=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
fi
DRY_RUN=${DRY_RUN:-false}
AGENTS_SKILLS_DIR=${OH_MY_AGENTS_AGENTS_SKILLS:-"$HOME/.agents/skills"}
# shellcheck disable=SC2034  # used by scripts/vendor.sh and scripts/prune-legacy.sh
VENDOR_DIR=${OH_MY_AGENTS_VENDOR_DIR:-"$HOME/.local/share/oh-my-agents/vendor"}
BACKUP_ROOT=${OH_MY_AGENTS_BACKUP_DIR:-"$HOME/.local/share/oh-my-agents/backups"}
# Prefer an exported OVERLAY (install.sh), then OH_MY_AGENTS_OVERLAY.
OVERLAY=${OVERLAY:-${OH_MY_AGENTS_OVERLAY:-}}

log() {
  printf '%s\n' "$*"
}

run() {
  if [ "$DRY_RUN" = true ]; then
    log "dry   $*"
    return 0
  fi
  "$@"
}

# Expand a leading ~ to $HOME; print the result.
expand_path() {
  # shellcheck disable=SC2088  # ~ and ~/ are literal case prefixes here, not paths to expand
  case $1 in
    "~") printf '%s\n' "$HOME" ;;
    "~/"*) printf '%s\n' "$HOME/${1#~/}" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

normalize_overlay() {
  [ -n "$OVERLAY" ] || return 0
  OVERLAY=$(expand_path "$OVERLAY")
  if [ -d "$OVERLAY" ]; then
    OVERLAY=$(CDPATH='' cd -- "$OVERLAY" && pwd)
  else
    log "overlay not a directory: $OVERLAY" >&2
    exit 1
  fi
}

# Resolve a repo-relative path; overlay wins when the file exists there.
core_file() {
  rel=$1
  if [ -n "$OVERLAY" ] && [ -f "$OVERLAY/$rel" ]; then
    printf '%s\n' "$OVERLAY/$rel"
  else
    printf '%s\n' "$REPO_ROOT/$rel"
  fi
}

chat_lang() {
  if [ -n "${OH_MY_AGENTS_LANG:-}" ]; then
    printf '%s' "$OH_MY_AGENTS_LANG"
    return
  fi
  if [ "$(uname -s)" = "Darwin" ] && command -v defaults >/dev/null 2>&1; then
    lang=$(defaults read -g AppleLanguages 2>/dev/null | sed -n 's/^ *"\([^"]*\)".*/\1/p' | head -1)
    if [ -n "$lang" ]; then
      printf '%s' "$lang"
      return
    fi
  fi
  lang=${LC_ALL:-${LANG:-en_US}}
  printf '%s' "${lang%%.*}"
}

# Record symlinks created in this run so a failed install can roll back.
CREATED_LINKS_FILE=${OH_MY_AGENTS_CREATED_LINKS_FILE:-}

record_created_link() {
  [ -n "$CREATED_LINKS_FILE" ] || return 0
  printf '%s\n' "$1" >> "$CREATED_LINKS_FILE"
}

rollback_created_links() {
  [ -n "$CREATED_LINKS_FILE" ] && [ -f "$CREATED_LINKS_FILE" ] || return 0
  while IFS= read -r link; do
    [ -L "$link" ] || continue
    rm -f "$link"
    log "rollback remove $link"
  done < "$CREATED_LINKS_FILE"
}

# Lazy timestamp so one run shares one backup directory.
backup_file() {
  src=$1
  [ -f "$src" ] || return 0
  if [ -z "${BACKUP_STAMP:-}" ]; then
    BACKUP_STAMP=$(date +%Y%m%d-%H%M%S)
    export BACKUP_STAMP
  fi
  dest_dir="$BACKUP_ROOT/$BACKUP_STAMP"
  rel=$(printf '%s' "$src" | sed "s|^$HOME/||")
  if [ "$DRY_RUN" = true ]; then
    log "dry   backup $src"
    return 0
  fi
  mkdir -p "$dest_dir/$(dirname "$rel")"
  cp "$src" "$dest_dir/$rel"
  log "bak   $src"
}

# Atomically replace dest with tmp only when content changed.
install_tmp_file() {
  tmp=$1
  dest=$2
  if [ -f "$dest" ] && cmp -s "$tmp" "$dest"; then
    log "ok    $dest"
    rm -f "$tmp"
    return 0
  fi
  if [ "$DRY_RUN" = true ]; then
    log "dry   write $dest"
    rm -f "$tmp"
    return 0
  fi
  if [ -f "$dest" ]; then
    backup_file "$dest"
  fi
  mkdir -p "$(dirname "$dest")"
  mv "$tmp" "$dest"
  log "write $dest"
}

render_agents() {
  dest=$1
  base=$(core_file "AGENTS.md")
  append=
  if [ -n "$OVERLAY" ] && [ -f "$OVERLAY/AGENTS.append.md" ]; then
    append="$OVERLAY/AGENTS.append.md"
  fi
  tmp=$(mktemp)
  lang=$(chat_lang)
  sed "s/{{OH_MY_AGENTS_LANG}}/$lang/g" "$base" > "$tmp"
  if [ -n "$append" ]; then
    printf '\n' >> "$tmp"
    cat "$append" >> "$tmp"
  fi
  install_tmp_file "$tmp" "$dest"
}

# Link every skill dir under core skills (plus overlay-only skills).
link_skills() {
  skills_dir=$1
  run mkdir -p "$skills_dir" "$AGENTS_SKILLS_DIR"
  for dir in "$REPO_ROOT/skills"/*/; do
    [ -f "${dir}SKILL.md" ] || continue
    name=$(basename "$dir")
    src=$dir
    if [ -n "$OVERLAY" ] && [ -f "$OVERLAY/skills/$name/SKILL.md" ]; then
      src="$OVERLAY/skills/$name/"
    fi
    link_one_skill "$skills_dir" "$name" "$src"
    link_one_skill "$AGENTS_SKILLS_DIR" "$name" "$src"
  done
  if [ -n "$OVERLAY" ] && [ -d "$OVERLAY/skills" ]; then
    for dir in "$OVERLAY/skills"/*/; do
      [ -f "${dir}SKILL.md" ] || continue
      name=$(basename "$dir")
      [ -f "$REPO_ROOT/skills/$name/SKILL.md" ] && continue
      link_one_skill "$skills_dir" "$name" "$dir"
      link_one_skill "$AGENTS_SKILLS_DIR" "$name" "$dir"
    done
  fi
  # Drop stale links that point into a repo/overlay skills dir but no longer exist.
  clean_stale_skill_links "$skills_dir"
  clean_stale_skill_links "$AGENTS_SKILLS_DIR"
}

link_one_skill() {
  dest_dir=$1
  name=$2
  src=$3
  link="$dest_dir/$name"
  if [ -L "$link" ] && [ "$(readlink "$link")" = "$src" ]; then
    return 0
  fi
  if [ "$DRY_RUN" = true ]; then
    log "dry   link $link -> $src"
    return 0
  fi
  if [ ! -e "$link" ] && [ ! -L "$link" ]; then
    record_created_link "$link"
  fi
  ln -sfn "$src" "$link"
  log "link  $link"
}

clean_stale_skill_links() {
  dir=$1
  [ -d "$dir" ] || return 0
  for link in "$dir"/*; do
    [ -L "$link" ] || continue
    name=$(basename "$link")
    target=$(readlink "$link")
    case $target in
      "$REPO_ROOT/skills/"* | *"/oh-my-agents/skills/"*)
        if [ ! -f "$link/SKILL.md" ]; then
          run rm -f "$link"
          log "clean $link (stale)"
        fi
        ;;
      *)
        if [ -n "$OVERLAY" ]; then
          case $target in
            "$OVERLAY/skills/"*)
              if [ ! -f "$link/SKILL.md" ]; then
                run rm -f "$link"
                log "clean $link (stale)"
              fi
              ;;
          esac
        fi
        ;;
    esac
  done
}

# Strip JSONC comments while leaving // inside strings intact.
strip_jsonc() {
  awk '
    BEGIN { in_block = 0 }
    {
      line = $0; out = ""; in_str = 0; esc = 0; i = 1; len = length(line)
      while (i <= len) {
        c = substr(line, i, 1); n = substr(line, i + 1, 1)
        if (in_block) {
          if (c == "*" && n == "/") { in_block = 0; i += 2; continue }
          i++; continue
        }
        if (in_str) {
          out = out c
          if (esc) { esc = 0 }
          else if (c == "\\") { esc = 1 }
          else if (c == "\"") { in_str = 0 }
          i++; continue
        }
        if (c == "\"") { in_str = 1; out = out c; i++; continue }
        if (c == "/" && n == "/") { break }
        if (c == "/" && n == "*") { in_block = 1; i += 2; continue }
        out = out c; i++
      }
      print out
    }
  ' "$1"
}

